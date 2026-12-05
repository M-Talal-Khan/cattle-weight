"""Classical DIP sticker detection and scale normalization."""

from __future__ import annotations

import math
from dataclasses import dataclass

import cv2
import numpy as np


@dataclass(frozen=True)
class StickerDetection:
    """Detected circular reference sticker and computed pixel-to-training scale factor."""

    found: bool
    center_xy: tuple[float, float] | None
    radius_px: float
    area_px: float
    circularity: float
    scale_factor: float
    method: str


def compute_target_radius_px(
    user_sticker_cm: float,
    training_sticker_cm: float = 4.4,
    reference_radius_px: float = 100.0,
) -> float:
    """Convert a known physical sticker diameter into the target radius in normalized px."""
    if user_sticker_cm <= 0 or training_sticker_cm <= 0:
        raise ValueError("Sticker diameters must be positive.")
    return reference_radius_px * (user_sticker_cm / training_sticker_cm)


def _contour_circularity(area: float, perimeter: float) -> float:
    if perimeter <= 0:
        return 0.0
    return float(4.0 * math.pi * area / (perimeter * perimeter))


def _fill_outer_silhouette(mask: np.ndarray) -> np.ndarray:
    """Fill interior holes of the foreground cow mask so stickers on the flank stay included."""
    mask_u8 = (mask > 0).astype(np.uint8) * 255
    contours, _ = cv2.findContours(mask_u8, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    filled = np.zeros_like(mask_u8)
    if contours:
        largest = max(contours, key=cv2.contourArea)
        cv2.drawContours(filled, [largest], -1, 255, thickness=-1)
    return filled


def detect_sticker_from_mask(
    binary_mask: np.ndarray,
    *,
    user_sticker_cm: float = 4.4,
    training_sticker_cm: float = 4.4,
    min_area_px: float = 50.0,
    max_area_px: float | None = None,
    min_circularity: float = 0.65,
) -> StickerDetection:
    """Detect the best circular sticker blob from a precomputed binary mask."""
    mask_u8 = (binary_mask > 0).astype(np.uint8) * 255
    k_open = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    k_close = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))
    cleaned = cv2.morphologyEx(mask_u8, cv2.MORPH_OPEN, k_open)
    cleaned = cv2.morphologyEx(cleaned, cv2.MORPH_CLOSE, k_close)

    contours, _ = cv2.findContours(cleaned, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    image_area = float(mask_u8.shape[0] * mask_u8.shape[1])
    area_cap = max_area_px if max_area_px is not None else image_area * 0.15

    best_score = -1.0
    best_data: tuple[tuple[float, float], float, float, float] | None = None

    for contour in contours:
        raw_area = float(cv2.contourArea(contour))
        if raw_area < min_area_px or raw_area > area_cap:
            continue
        x, y, w, h = cv2.boundingRect(contour)
        if h == 0 or not (0.50 <= (w / float(h)) <= 2.0):
            continue

        # Use convex hull to heal edge notches caused by specular sunlight glare on the sticker.
        hull = cv2.convexHull(contour)
        hull_area = float(cv2.contourArea(hull))
        if hull_area <= 0 or (raw_area / hull_area) < 0.72:
            continue
        perimeter = float(cv2.arcLength(hull, closed=True))
        circ = _contour_circularity(hull_area, perimeter)
        if circ < min_circularity:
            continue

        # Combine circularity with log-area so a real sticker beats tiny circular noise specks.
        score = (circ**2) * math.log1p(hull_area)
        if score > best_score:
            moments = cv2.moments(hull)
            if moments["m00"] > 0:
                cx = float(moments["m10"] / moments["m00"])
                cy = float(moments["m01"] / moments["m00"])
            else:
                cx, cy = x + w / 2.0, y + h / 2.0
            radius_px = math.sqrt(hull_area / math.pi)
            best_score = score
            best_data = ((cx, cy), radius_px, hull_area, circ)

    if best_data is None:
        return StickerDetection(
            found=False,
            center_xy=None,
            radius_px=0.0,
            area_px=0.0,
            circularity=0.0,
            scale_factor=0.0,
            method="none",
        )

    center_xy, radius_px, area, circ = best_data
    target_r = compute_target_radius_px(user_sticker_cm, training_sticker_cm)
    return StickerDetection(
        found=True,
        center_xy=center_xy,
        radius_px=radius_px,
        area_px=area,
        circularity=circ,
        scale_factor=target_r / radius_px,
        method="contour",
    )


def _hough_fallback(
    image_bgr: np.ndarray,
    *,
    region_mask: np.ndarray | None = None,
    user_sticker_cm: float,
    training_sticker_cm: float,
    min_radius_px: int = 10,
    max_radius_px: int = 120,
) -> StickerDetection:
    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    if region_mask is not None:
        gray = cv2.bitwise_and(gray, gray, mask=region_mask)
    blurred = cv2.GaussianBlur(gray, (5, 5), 1.2)
    edges = cv2.Canny(blurred, 50, 150)
    if int(np.count_nonzero(edges)) == 0:
        return StickerDetection(False, None, 0.0, 0.0, 0.0, 0.0, "none")

    circles = cv2.HoughCircles(
        blurred,
        cv2.HOUGH_GRADIENT,
        dp=1.2,
        minDist=max(20, min_radius_px * 2),
        param1=100,
        param2=28,
        minRadius=min_radius_px,
        maxRadius=max_radius_px,
    )
    if circles is None or len(circles[0]) == 0:
        return StickerDetection(False, None, 0.0, 0.0, 0.0, 0.0, "none")

    for cand in circles[0]:
        cx, cy, r = (float(v) for v in cand)
        ix, iy = int(round(cx)), int(round(cy))
        if region_mask is not None:
            if not (0 <= iy < region_mask.shape[0] and 0 <= ix < region_mask.shape[1]):
                continue
            if region_mask[iy, ix] == 0:
                continue
        target_r = compute_target_radius_px(user_sticker_cm, training_sticker_cm)
        return StickerDetection(
            found=True,
            center_xy=(cx, cy),
            radius_px=r,
            area_px=math.pi * r * r,
            circularity=1.0,
            scale_factor=target_r / r,
            method="hough",
        )

    return StickerDetection(False, None, 0.0, 0.0, 0.0, 0.0, "none")


def detect_sticker(
    image_bgr: np.ndarray,
    *,
    region_mask: np.ndarray | None = None,
    hsv_ranges: list[tuple[tuple[int, int, int], tuple[int, int, int]]] | None = None,
    user_sticker_cm: float = 4.4,
    training_sticker_cm: float = 4.4,
    min_area_px: float = 50.0,
    min_circularity: float = 0.65,
    use_hough_fallback: bool = True,
    max_work_dim: int = 1024,
) -> StickerDetection:
    """Detect a circular reference sticker in a BGR image and compute scale factor s.

    When `region_mask` (the segmented cow mask) is supplied, search is restricted strictly to
    the interior of the cow silhouette with area bounds proportional to cow area (0.12%–6%),
    eliminating background leaves/tags and specular glare fragmentation.
    """
    if image_bgr.ndim != 3 or image_bgr.shape[2] != 3:
        raise ValueError("Expected BGR image with shape (H, W, 3).")

    h_orig, w_orig = image_bgr.shape[:2]
    longest = max(h_orig, w_orig)
    inv_resize = 1.0
    work_bgr = image_bgr
    work_region: np.ndarray | None = None

    if max_work_dim > 0 and longest > max_work_dim:
        resize_ratio = max_work_dim / float(longest)
        inv_resize = 1.0 / resize_ratio
        new_size = (
            max(1, int(round(w_orig * resize_ratio))),
            max(1, int(round(h_orig * resize_ratio))),
        )
        work_bgr = cv2.resize(image_bgr, new_size, interpolation=cv2.INTER_AREA)
        if region_mask is not None:
            work_region = cv2.resize(
                (region_mask > 0).astype(np.uint8) * 255,
                new_size,
                interpolation=cv2.INTER_NEAREST,
            )
    elif region_mask is not None:
        work_region = (region_mask > 0).astype(np.uint8) * 255

    eff_min_area = min_area_px
    eff_max_area: float | None = None
    if work_region is not None:
        work_region = _fill_outer_silhouette(work_region)
        cow_area = float(np.count_nonzero(work_region))
        if cow_area > 500.0:
            # Dataset stickers are ~1.0%-1.5% of cow mask area; allow generous 0.12%-6.5% band.
            eff_min_area = max(min_area_px, cow_area * 0.0012)
            eff_max_area = cow_area * 0.065
            erode_k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
            work_region = cv2.erode(work_region, erode_k)

    if hsv_ranges is None:
        # Measured B3/B4 yellow-lime sticker HSV (including low-S sunlit glare) + orange/red.
        hsv_ranges = [
            ((8, 20, 125), (52, 255, 255)),
            ((0, 80, 80), (25, 255, 255)),
            ((165, 80, 80), (179, 255, 255)),
        ]

    hsv = cv2.cvtColor(work_bgr, cv2.COLOR_BGR2HSV)
    combined_mask = np.zeros(hsv.shape[:2], dtype=np.uint8)
    for lower, upper in hsv_ranges:
        part = cv2.inRange(hsv, np.array(lower, dtype=np.uint8), np.array(upper, dtype=np.uint8))
        combined_mask = cv2.bitwise_or(combined_mask, part)

    # Also fuse CIE LAB yellow channel (b* > 142 with bright L > 135) for washed-out yellow stickers.
    lab = cv2.cvtColor(work_bgr, cv2.COLOR_BGR2LAB)
    lab_yellow = cv2.inRange(
        lab, np.array([135, 0, 142], dtype=np.uint8), np.array([255, 255, 255], dtype=np.uint8)
    )
    combined_mask = cv2.bitwise_or(combined_mask, lab_yellow)

    if work_region is not None:
        combined_mask = cv2.bitwise_and(combined_mask, work_region)

    min_r_hough = max(8, int(math.sqrt(eff_min_area / math.pi)))
    max_r_hough = (
        min(150, max(min_r_hough + 5, int(math.sqrt(eff_max_area / math.pi))))
        if eff_max_area is not None
        else 150
    )

    result = detect_sticker_from_mask(
        combined_mask,
        user_sticker_cm=user_sticker_cm,
        training_sticker_cm=training_sticker_cm,
        min_area_px=eff_min_area,
        max_area_px=eff_max_area,
        min_circularity=min_circularity,
    )
    if not result.found and use_hough_fallback:
        result = _hough_fallback(
            work_bgr,
            region_mask=work_region,
            user_sticker_cm=user_sticker_cm,
            training_sticker_cm=training_sticker_cm,
            min_radius_px=min_r_hough,
            max_radius_px=max_r_hough,
        )

    if not result.found or inv_resize == 1.0:
        return result

    orig_radius = result.radius_px * inv_resize
    orig_area = result.area_px * (inv_resize**2)
    orig_center = (
        (result.center_xy[0] * inv_resize, result.center_xy[1] * inv_resize)
        if result.center_xy is not None
        else None
    )
    target_r = compute_target_radius_px(user_sticker_cm, training_sticker_cm)
    return StickerDetection(
        found=True,
        center_xy=orig_center,
        radius_px=orig_radius,
        area_px=orig_area,
        circularity=result.circularity,
        scale_factor=target_r / orig_radius,
        method=result.method,
    )
