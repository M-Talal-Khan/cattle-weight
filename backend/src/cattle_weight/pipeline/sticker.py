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


def detect_sticker_from_mask(
    binary_mask: np.ndarray,
    *,
    user_sticker_cm: float = 4.4,
    training_sticker_cm: float = 4.4,
    min_area_px: float = 50.0,
    max_area_px: float | None = None,
    min_circularity: float = 0.70,
) -> StickerDetection:
    """Detect the best circular sticker blob from a precomputed binary mask."""
    mask_u8 = (binary_mask > 0).astype(np.uint8) * 255
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    cleaned = cv2.morphologyEx(mask_u8, cv2.MORPH_OPEN, kernel)
    cleaned = cv2.morphologyEx(cleaned, cv2.MORPH_CLOSE, kernel)

    contours, _ = cv2.findContours(cleaned, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    image_area = float(mask_u8.shape[0] * mask_u8.shape[1])
    area_cap = max_area_px if max_area_px is not None else image_area * 0.15

    best_score = -1.0
    best_data: tuple[tuple[float, float], float, float, float] | None = None

    for contour in contours:
        area = float(cv2.contourArea(contour))
        if area < min_area_px or area > area_cap:
            continue
        perimeter = float(cv2.arcLength(contour, closed=True))
        circ = _contour_circularity(area, perimeter)
        if circ < min_circularity:
            continue
        # Prefer blobs close to circularity 1.0 with plausible size
        score = circ - abs(1.0 - circ)
        if score > best_score:
            moments = cv2.moments(contour)
            if moments["m00"] > 0:
                cx = float(moments["m10"] / moments["m00"])
                cy = float(moments["m01"] / moments["m00"])
            else:
                x, y, w, h = cv2.boundingRect(contour)
                cx, cy = x + w / 2.0, y + h / 2.0
            radius_px = math.sqrt(area / math.pi)
            best_score = score
            best_data = ((cx, cy), radius_px, area, circ)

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
    user_sticker_cm: float,
    training_sticker_cm: float,
    min_radius_px: int = 8,
    max_radius_px: int = 150,
) -> StickerDetection:
    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 1.2)
    # Run Canny first to ensure edge contrast exists before HoughCircles.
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

    cx, cy, r = (float(v) for v in circles[0][0])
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


def detect_sticker(
    image_bgr: np.ndarray,
    *,
    hsv_ranges: list[tuple[tuple[int, int, int], tuple[int, int, int]]] | None = None,
    user_sticker_cm: float = 4.4,
    training_sticker_cm: float = 4.4,
    min_area_px: float = 50.0,
    min_circularity: float = 0.70,
    use_hough_fallback: bool = True,
    max_work_dim: int = 1024,
) -> StickerDetection:
    """Detect a circular reference sticker in a BGR image and compute scale factor s.

    Args:
        image_bgr: Input image in OpenCV BGR uint8 format.
        hsv_ranges: Optional list of (lower_hsv, upper_hsv) tuples. Defaults to bright
            orange/red/yellow/green sticker ranges (tunable per batch on Kaggle).
        user_sticker_cm: Physical diameter (cm) of the sticker in this image.
        training_sticker_cm: Reference training sticker diameter (cm) (B3≈4.4, B4≈10.0).
        min_area_px: Minimum blob area in pixels (at working resolution) to reject speckles.
        min_circularity: Minimum circularity 4*pi*A/P^2 in [0, 1].
        use_hough_fallback: Fall back to Canny + HoughCircles when HSV mask finds nothing.
        max_work_dim: Downscale large images to this max dimension for ~16x faster DIP/Hough,
            then map radius_px and center_xy back to original image pixels.
    """
    if image_bgr.ndim != 3 or image_bgr.shape[2] != 3:
        raise ValueError("Expected BGR image with shape (H, W, 3).")

    h_orig, w_orig = image_bgr.shape[:2]
    longest = max(h_orig, w_orig)
    inv_resize = 1.0
    work_bgr = image_bgr
    if max_work_dim > 0 and longest > max_work_dim:
        resize_ratio = max_work_dim / float(longest)
        inv_resize = 1.0 / resize_ratio
        work_bgr = cv2.resize(
            image_bgr,
            (max(1, int(round(w_orig * resize_ratio))), max(1, int(round(h_orig * resize_ratio)))),
            interpolation=cv2.INTER_AREA,
        )

    if hsv_ranges is None:
        # Measured B3/B4 dataset sticker HSV (p50 H=34, S=76-82, V=227-247) + orange/red.
        hsv_ranges = [
            ((10, 40, 135), (48, 255, 255)),
            ((0, 90, 80), (25, 255, 255)),
            ((165, 90, 80), (179, 255, 255)),
        ]

    hsv = cv2.cvtColor(work_bgr, cv2.COLOR_BGR2HSV)
    combined_mask = np.zeros(hsv.shape[:2], dtype=np.uint8)
    for lower, upper in hsv_ranges:
        part = cv2.inRange(hsv, np.array(lower, dtype=np.uint8), np.array(upper, dtype=np.uint8))
        combined_mask = cv2.bitwise_or(combined_mask, part)

    result = detect_sticker_from_mask(
        combined_mask,
        user_sticker_cm=user_sticker_cm,
        training_sticker_cm=training_sticker_cm,
        min_area_px=min_area_px,
        min_circularity=min_circularity,
    )
    if not result.found and use_hough_fallback:
        result = _hough_fallback(
            work_bgr,
            user_sticker_cm=user_sticker_cm,
            training_sticker_cm=training_sticker_cm,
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
