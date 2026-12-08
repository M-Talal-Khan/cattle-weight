"""Classical DIP sticker detection and scale normalization.

Uses multi-cue Digital Image Processing inside the segmented cow silhouette:
1. HSV chromatic thresholding (yellow-green dataset stickers + high-sat markers)
2. Coat-color subtraction in CIE LAB (chromatic distance from median cow hide)
3. Morphological White Top-Hat transform on luminance (recovers sunlit/glared stickers)
4. Geometric filtering (area ratio, solidity, aspect ratio, circularity) + LAB annulus
   (inner disc vs. surrounding ring) contrast scoring, with Canny + Hough fallback.
"""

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
    """Fill interior holes of the cow mask and trim lower legs where hooves/ground sit."""
    mask_u8 = (mask > 0).astype(np.uint8) * 255
    contours, _ = cv2.findContours(mask_u8, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    filled = np.zeros_like(mask_u8)
    if contours:
        largest = max(contours, key=cv2.contourArea)
        cv2.drawContours(filled, [largest], -1, 255, thickness=-1)
        _, y, _, bh = cv2.boundingRect(largest)
        # Stickers are placed on the body/flank, never on the bottom 22% (lower legs/hooves).
        cutoff_y = y + int(round(bh * 0.78))
        filled[cutoff_y:, :] = 0
    return filled


def _annulus_lab_contrast(
    lab_img: np.ndarray,
    cx: float,
    cy: float,
    radius: float,
    valid_region: np.ndarray | None,
) -> float:
    """Measure CIE LAB contrast between the candidate disc and its immediate outer ring."""
    h, w = lab_img.shape[:2]
    icx, icy = int(round(cx)), int(round(cy))
    r_in = max(2, int(round(radius * 0.85)))
    r_out_inner = max(r_in + 2, int(round(radius * 1.18)))
    r_out_outer = max(r_out_inner + 3, int(round(radius * 1.65)))

    y1 = max(0, icy - r_out_outer)
    y2 = min(h, icy + r_out_outer + 1)
    x1 = max(0, icx - r_out_outer)
    x2 = min(w, icx + r_out_outer + 1)
    if y2 <= y1 or x2 <= x1:
        return 0.0

    yy, xx = np.ogrid[y1:y2, x1:x2]
    dist_sq = (xx - cx) ** 2 + (yy - cy) ** 2
    inner_mask = dist_sq <= (r_in**2)
    ring_mask = (dist_sq >= (r_out_inner**2)) & (dist_sq <= (r_out_outer**2))
    if valid_region is not None:
        sub_reg = valid_region[y1:y2, x1:x2] > 0
        ring_mask = ring_mask & sub_reg

    if int(np.count_nonzero(inner_mask)) < 8 or int(np.count_nonzero(ring_mask)) < 8:
        return 12.5

    sub_lab = lab_img[y1:y2, x1:x2].astype(np.float64)
    mean_in = np.mean(sub_lab[inner_mask], axis=0)
    mean_out = np.mean(sub_lab[ring_mask], axis=0)
    # Per-pixel LAB distance avoids cancellation when a red crosshair (+) sits on a yellow disc.
    per_px_dist = float(np.mean(np.linalg.norm(sub_lab[inner_mask] - mean_out, axis=1)))
    return max(float(np.linalg.norm(mean_in - mean_out)), per_px_dist)


def _seal_crosshair_gaps(binary_mask: np.ndarray, close_size: int = 19) -> np.ndarray:
    """Bridge internal crosshairs (+, text, glare lines) splitting a sticker into wedges.

    Drops tiny isolated specks (<12 px) first so noise never merges, then applies an
    elliptical morphological closing (`dilate` + `erode`) which fuses adjacent sticker
    quadrants across a red/dark crosshair without expanding the outer circle boundary.
    """
    mask_u8 = (binary_mask > 0).astype(np.uint8) * 255
    num_labels, labels, stats, _ = cv2.connectedComponentsWithStats(mask_u8, connectivity=8)
    filtered = np.zeros_like(mask_u8)
    for lbl in range(1, num_labels):
        if stats[lbl, cv2.CC_STAT_AREA] >= 12:
            filtered[labels == lbl] = 255
    k_bridge = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (close_size, close_size))
    return cv2.morphologyEx(filtered, cv2.MORPH_CLOSE, k_bridge)


def detect_sticker_from_mask(
    binary_mask: np.ndarray,
    *,
    user_sticker_cm: float = 4.4,
    training_sticker_cm: float = 4.4,
    min_area_px: float = 50.0,
    max_area_px: float | None = None,
    min_circularity: float = 0.65,
    lab_img: np.ndarray | None = None,
    valid_region: np.ndarray | None = None,
) -> StickerDetection:
    """Detect the best circular sticker blob from a binary mask."""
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
        if h == 0 or not (0.55 <= (w / float(h)) <= 1.80):
            continue

        hull = cv2.convexHull(contour)
        hull_area = float(cv2.contourArea(hull))
        if hull_area <= 0 or hull_area > area_cap or (raw_area / hull_area) < 0.74:
            continue
        perimeter = float(cv2.arcLength(hull, closed=True))
        circ = _contour_circularity(hull_area, perimeter)
        if circ < min_circularity:
            continue

        moments = cv2.moments(hull)
        if moments["m00"] > 0:
            cx = float(moments["m10"] / moments["m00"])
            cy = float(moments["m01"] / moments["m00"])
        else:
            cx, cy = x + w / 2.0, y + h / 2.0
        radius_px = math.sqrt(hull_area / math.pi)

        if lab_img is not None:
            contrast = _annulus_lab_contrast(lab_img, cx, cy, radius_px, valid_region)
            if contrast < 12.0:
                continue
            score = (circ**2) * contrast
        else:
            score = (circ**2) * math.log1p(hull_area)

        if score > best_score:
            best_score = score
            best_data = ((cx, cy), radius_px, hull_area, circ)

    if best_data is None:
        return StickerDetection(False, None, 0.0, 0.0, 0.0, 0.0, "none")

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

    lab_img = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)
    best_cand: tuple[float, float, float] | None = None
    best_contrast = -1.0
    for cand in circles[0][:8]:
        cx, cy, r = (float(v) for v in cand)
        ix, iy = int(round(cx)), int(round(cy))
        if region_mask is not None:
            if not (0 <= iy < region_mask.shape[0] and 0 <= ix < region_mask.shape[1]):
                continue
            if region_mask[iy, ix] == 0:
                continue
        contrast = _annulus_lab_contrast(lab_img, cx, cy, r, region_mask)
        if contrast > best_contrast:
            best_contrast = contrast
            best_cand = (cx, cy, r)

    if best_cand is None:
        return StickerDetection(False, None, 0.0, 0.0, 0.0, 0.0, "none")

    cx, cy, r = best_cand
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
    region_mask: np.ndarray | None = None,
    hsv_ranges: list[tuple[tuple[int, int, int], tuple[int, int, int]]] | None = None,
    user_sticker_cm: float = 4.4,
    training_sticker_cm: float = 4.4,
    min_area_px: float = 50.0,
    min_circularity: float = 0.65,
    use_hough_fallback: bool = True,
    max_work_dim: int = 1024,
) -> StickerDetection:
    """Detect a circular reference sticker in a BGR image and compute scale factor s."""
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
            # Sticker is ~1%-1.6% of torso mask; allow 0.15%-9.0% for real & close-up cows.
            eff_min_area = max(min_area_px, cow_area * 0.0015)
            eff_max_area = cow_area * 0.09
            erode_k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))
            work_region = cv2.erode(work_region, erode_k)

    custom_hsv = hsv_ranges is not None
    if hsv_ranges is None:
        hsv_ranges = [
            ((18, 28, 105), (52, 255, 255)),
            ((0, 175, 130), (17, 255, 255)),
            ((166, 145, 130), (179, 255, 255)),
        ]

    hsv = cv2.cvtColor(work_bgr, cv2.COLOR_BGR2HSV)
    lab = cv2.cvtColor(work_bgr, cv2.COLOR_BGR2LAB)

    hsv_mask = np.zeros(hsv.shape[:2], dtype=np.uint8)
    for lower, upper in hsv_ranges:
        part = cv2.inRange(hsv, np.array(lower, dtype=np.uint8), np.array(upper, dtype=np.uint8))
        hsv_mask = cv2.bitwise_or(hsv_mask, part)

    def _build_saturation_ladder() -> list[np.ndarray]:
        """Build crisp-to-pale HSV masks so vivid stickers do not bleed into flash-lit fur."""
        if custom_hsv:
            return [hsv_mask]
        m_dark_y = cv2.inRange(
            hsv, np.array((19, 120, 70), dtype=np.uint8), np.array((36, 255, 255), dtype=np.uint8)
        )
        m_orange_red = cv2.bitwise_or(
            cv2.inRange(
                hsv,
                np.array((0, 175, 130), dtype=np.uint8),
                np.array((17, 255, 255), dtype=np.uint8),
            ),
            cv2.inRange(
                hsv,
                np.array((166, 145, 130), dtype=np.uint8),
                np.array((179, 255, 255), dtype=np.uint8),
            ),
        )
        m_accents = cv2.bitwise_or(m_dark_y, m_orange_red)
        m_vivid = cv2.bitwise_or(
            cv2.inRange(
                hsv,
                np.array((17, 80, 95), dtype=np.uint8),
                np.array((48, 255, 255), dtype=np.uint8),
            ),
            m_accents,
        )
        m_mid = cv2.bitwise_or(
            cv2.inRange(
                hsv,
                np.array((17, 52, 100), dtype=np.uint8),
                np.array((50, 255, 255), dtype=np.uint8),
            ),
            m_accents,
        )
        m_pale_y = cv2.bitwise_or(
            cv2.inRange(
                hsv,
                np.array((16, 28, 100), dtype=np.uint8),
                np.array((54, 255, 255), dtype=np.uint8),
            ),
            m_dark_y,
        )
        return [m_vivid, m_mid, m_pale_y, hsv_mask]

    def _pick_best(
        masks: list[np.ndarray],
        *,
        max_area_override: float | None = eff_max_area,
        circ_floor: float = min_circularity,
    ) -> StickerDetection:
        best_res = StickerDetection(False, None, 0.0, 0.0, 0.0, 0.0, "none")
        best_rnk = -1.0
        for cmask in masks:
            cand = detect_sticker_from_mask(
                cmask,
                user_sticker_cm=user_sticker_cm,
                training_sticker_cm=training_sticker_cm,
                min_area_px=eff_min_area,
                max_area_px=max_area_override,
                min_circularity=circ_floor,
                lab_img=lab if work_region is not None else None,
                valid_region=work_region,
            )
            if cand.found and cand.center_xy is not None:
                contrast = _annulus_lab_contrast(
                    lab, cand.center_xy[0], cand.center_xy[1], cand.radius_px, work_region
                )
                rnk = (cand.circularity**2) * contrast
                if rnk > best_rnk:
                    best_rnk = rnk
                    best_res = cand
        return best_res

    ladder_masks = _build_saturation_ladder()
    if work_region is not None and int(np.count_nonzero(work_region)) > 500:
        reg_bool = work_region > 0
        cow_px = float(np.count_nonzero(reg_bool))
        # Tier 1: Multi-saturation chromatic masks (vivid S>=80 down to pale S>=28) + gap bridging
        max_r_est = math.sqrt((eff_max_area or 3600.0) / math.pi)
        bridge_k = max(19, min(33, int(round(max_r_est * 0.72)) | 1))
        tier1_masks: list[np.ndarray] = []
        for base_mask in ladder_masks:
            reg_mask = cv2.bitwise_and(base_mask, work_region)
            tier1_masks.append(reg_mask)
            tier1_masks.append(_seal_crosshair_gaps(reg_mask, close_size=bridge_k))
        result = _pick_best(tier1_masks, max_area_override=eff_max_area, circ_floor=0.70)

        # Tier 2: Sunlit/bleached fallback (top 1.8% Top-Hat & Coat-DeltaE) only if Tier 1 misses
        if not result.found:
            med_a = float(np.median(lab[:, :, 1][reg_bool]))
            med_b = float(np.median(lab[:, :, 2][reg_bool]))
            delta_ab = np.hypot(
                lab[:, :, 1].astype(np.float32) - med_a,
                lab[:, :, 2].astype(np.float32) - med_b,
            )
            p98_ab = max(14.0, float(np.percentile(delta_ab[reg_bool], 98.2)))
            m_chroma = ((delta_ab >= p98_ab) & reg_bool).astype(np.uint8) * 255

            max_d = max(21, int(round(2.2 * math.sqrt((cow_px * 0.03) / math.pi))) | 1)
            th_kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (max_d, max_d))
            tophat = cv2.morphologyEx(lab[:, :, 0], cv2.MORPH_TOPHAT, th_kernel)
            p98_th = max(16.0, float(np.percentile(tophat[reg_bool], 98.2)))
            m_tophat = ((tophat >= p98_th) & reg_bool).astype(np.uint8) * 255

            glare_cap = min(eff_max_area or cow_px, cow_px * 0.032)
            result = _pick_best(
                [_seal_crosshair_gaps(m_chroma, 15), _seal_crosshair_gaps(m_tophat, 15)],
                max_area_override=glare_cap,
                circ_floor=min_circularity,
            )
    else:
        unmasked_tier: list[np.ndarray] = []
        for base_mask in ladder_masks:
            unmasked_tier.append(base_mask)
            unmasked_tier.append(_seal_crosshair_gaps(base_mask, 19))
        result = _pick_best(unmasked_tier)
    if not result.found and use_hough_fallback:
        min_r_hough = max(8, int(math.sqrt(eff_min_area / math.pi)))
        max_r_hough = (
            min(150, max(min_r_hough + 5, int(math.sqrt(eff_max_area / math.pi))))
            if eff_max_area is not None
            else 150
        )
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
