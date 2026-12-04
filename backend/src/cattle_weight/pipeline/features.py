"""2D DIP shape and boundary feature extraction from binary cow masks."""

from __future__ import annotations

import math

import cv2
import numpy as np

# Freeman 8-direction lookup indexed by (sign(dx) + 1, sign(dy) + 1).
# Image coordinates: +x right (0), -y up (2), -x left (4), +y down (6).
_FREEMAN_CODES = {
    (1, 0): 0,
    (1, -1): 1,
    (0, -1): 2,
    (-1, -1): 3,
    (-1, 0): 4,
    (-1, 1): 5,
    (0, 1): 6,
    (1, 1): 7,
}

_STAT_NAMES = ("mean", "std", "q25", "q75", "min", "max", "median")


def _summary_stats(values: np.ndarray, prefix: str) -> dict[str, float]:
    """Compute the 7 standard summary statistics used by SDCPC, BAS, and CCS."""
    if values.size == 0:
        return {f"{prefix}_{name}": 0.0 for name in _STAT_NAMES}
    return {
        f"{prefix}_mean": float(np.mean(values)),
        f"{prefix}_std": float(np.std(values)),
        f"{prefix}_q25": float(np.percentile(values, 25)),
        f"{prefix}_q75": float(np.percentile(values, 75)),
        f"{prefix}_min": float(np.min(values)),
        f"{prefix}_max": float(np.max(values)),
        f"{prefix}_median": float(np.median(values)),
    }


def _largest_contour(binary_mask: np.ndarray) -> np.ndarray:
    """Extract the largest external contour using chain_approx_none for dense boundary steps."""
    mask_u8 = (binary_mask > 0).astype(np.uint8) * 255
    contours, _ = cv2.findContours(mask_u8, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    if not contours:
        raise ValueError("Mask contains no foreground contour.")
    return max(contours, key=cv2.contourArea)


def _freeman_chain_codes(contour_xy: np.ndarray) -> np.ndarray:
    """Compute Freeman 8-direction chain codes between consecutive dense contour points."""
    if len(contour_xy) < 2:
        return np.array([], dtype=np.float64)

    pts = np.vstack([contour_xy, contour_xy[0:1]])
    diffs = np.diff(pts, axis=0)
    codes: list[int] = []
    for dx, dy in diffs:
        sx = 0 if dx == 0 else (1 if dx > 0 else -1)
        sy = 0 if dy == 0 else (1 if dy > 0 else -1)
        if sx == 0 and sy == 0:
            continue
        codes.append(_FREEMAN_CODES[(sx, sy)])
    return np.asarray(codes, dtype=np.float64)


def extract_2d_mask_features(
    binary_mask: np.ndarray, scale_factor: float = 1.0
) -> dict[str, float]:
    """Extract the 34 scale-normalized 2D shape features from a binary cow mask.

    Feature groups (matching Cattle_Weight_Project_Guide.md Section 4.6):
    - BC (3): bounding box width, height, contour perimeter (scaled by s)
    - HM (7): log-transformed Hu moments (scale-invariant)
    - SDCPC (7): centroid-to-contour distance stats (scaled by s)
    - CH (3): convex hull area (scaled by s^2), hull perimeter (scaled by s), solidity
    - BAS (7): beam angle stats around centroid (scale-invariant)
    - CCS (7): Freeman 8-direction chain code stats (scale-invariant)
    """
    if scale_factor <= 0:
        raise ValueError("scale_factor must be positive.")

    contour = _largest_contour(binary_mask)
    pts = contour.reshape(-1, 2).astype(np.float64)
    area = float(cv2.contourArea(contour))
    perimeter = float(cv2.arcLength(contour, closed=True))
    _, _, bbox_w, bbox_h = cv2.boundingRect(contour)

    features: dict[str, float] = {
        "bc_bbox_width": float(bbox_w) * scale_factor,
        "bc_bbox_height": float(bbox_h) * scale_factor,
        "bc_perimeter": perimeter * scale_factor,
    }

    # Hu moments: -sign(h) * log10(|h|) with safe guard for exact zeros
    moments = cv2.moments(contour)
    hu = cv2.HuMoments(moments).flatten()
    for idx, val in enumerate(hu, start=1):
        if val == 0.0:
            features[f"hm_{idx}"] = 0.0
        else:
            features[f"hm_{idx}"] = float(-math.copysign(1.0, val) * math.log10(abs(val)))

    if moments["m00"] > 0:
        cx = float(moments["m10"] / moments["m00"])
        cy = float(moments["m01"] / moments["m00"])
    else:
        cx, cy = float(np.mean(pts[:, 0])), float(np.mean(pts[:, 1]))

    dx = pts[:, 0] - cx
    dy = pts[:, 1] - cy
    distances = np.hypot(dx, dy) * scale_factor
    features.update(_summary_stats(distances, "sdcpc"))

    hull = cv2.convexHull(contour)
    hull_area = float(cv2.contourArea(hull))
    hull_perimeter = float(cv2.arcLength(hull, closed=True))
    solidity = (area / hull_area) if hull_area > 0 else 0.0
    features["ch_area"] = hull_area * (scale_factor**2)
    features["ch_perimeter"] = hull_perimeter * scale_factor
    features["ch_solidity"] = float(solidity)

    angles = np.arctan2(dy, dx)
    features.update(_summary_stats(angles, "bas"))

    chain_codes = _freeman_chain_codes(contour.reshape(-1, 2))
    features.update(_summary_stats(chain_codes, "ccs"))

    return features
