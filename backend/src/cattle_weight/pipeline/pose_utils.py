"""Anatomical keypoint mapping and body measurement / KPD feature extraction."""

from __future__ import annotations

import math
import re
from itertools import combinations

import numpy as np

# Canonical 9-keypoint order used consistently by YOLO-pose training and inference.
CANONICAL_KEYPOINTS: tuple[str, ...] = (
    "withers",
    "pin_bone",
    "shoulder_bone",
    "front_girth_top",
    "front_girth_bottom",
    "rear_girth_top",
    "rear_girth_bottom",
    "height_top",
    "height_bottom",
)

_KEYPOINT_ALIASES: dict[str, str] = {
    "withers": "withers",
    "wither": "withers",
    "pin_bone": "pin_bone",
    "pinbone": "pin_bone",
    "pin": "pin_bone",
    "hip": "pin_bone",
    "shoulder_bone": "shoulder_bone",
    "shoulderbone": "shoulder_bone",
    "shoulder": "shoulder_bone",
    "front_girth_top": "front_girth_top",
    "front_girth_upper": "front_girth_top",
    "heart_girth_top": "front_girth_top",
    "front_girth_bottom": "front_girth_bottom",
    "front_girth_lower": "front_girth_bottom",
    "heart_girth_bottom": "front_girth_bottom",
    "rear_girth_top": "rear_girth_top",
    "rear_girth_upper": "rear_girth_top",
    "rear_girth_bottom": "rear_girth_bottom",
    "rear_girth_lower": "rear_girth_bottom",
    "height_top": "height_top",
    "top_height": "height_top",
    "height_bottom": "height_bottom",
    "bottom_height": "height_bottom",
    "ground_line": "height_bottom",
}


def normalize_keypoint_name(raw_name: str) -> str:
    """Normalize raw COCO/dataset keypoint labels to one of CANONICAL_KEYPOINTS."""
    cleaned = raw_name.strip().lower().replace("-", "_").replace(" ", "_")
    # Strip leading numeric prefixes like "1_wither" or "8_Height_top" from Acme AI JSONs.
    cleaned = re.sub(r"^\d+_", "", cleaned)
    while "__" in cleaned:
        cleaned = cleaned.replace("__", "_")
    if cleaned not in _KEYPOINT_ALIASES:
        raise ValueError(f"Unknown keypoint name: {raw_name!r}")
    return _KEYPOINT_ALIASES[cleaned]


def map_keypoints_by_name(
    raw_keypoints: dict[str, tuple[float, float]],
) -> dict[str, tuple[float, float]]:
    """Map raw named keypoints to canonical names (handles B3/B4 ordering differences)."""
    mapped: dict[str, tuple[float, float]] = {}
    for name, xy in raw_keypoints.items():
        canonical = normalize_keypoint_name(name)
        mapped[canonical] = (float(xy[0]), float(xy[1]))
    missing = [kp for kp in CANONICAL_KEYPOINTS if kp not in mapped]
    if missing:
        raise ValueError(f"Missing required keypoints: {missing}")
    return mapped


def keypoints_array_to_dict(kpts_xy: np.ndarray) -> dict[str, tuple[float, float]]:
    """Convert a (9, 2) array ordered by CANONICAL_KEYPOINTS into a named dict."""
    arr = np.asarray(kpts_xy, dtype=np.float64)
    if arr.shape != (len(CANONICAL_KEYPOINTS), 2):
        raise ValueError(f"Expected shape ({len(CANONICAL_KEYPOINTS)}, 2), got {arr.shape}")
    return {
        name: (float(arr[i, 0]), float(arr[i, 1])) for i, name in enumerate(CANONICAL_KEYPOINTS)
    }


def _dist(p1: tuple[float, float], p2: tuple[float, float]) -> float:
    return float(math.hypot(p1[0] - p2[0], p1[1] - p2[1]))


def extract_pose_features(
    keypoints: dict[str, tuple[float, float]],
    scale_factor: float = 1.0,
) -> dict[str, float]:
    """Extract 44 scale-normalized pose features: 8 BM + 36 KPD pairwise distances."""
    if scale_factor <= 0:
        raise ValueError("scale_factor must be positive.")
    kpts = map_keypoints_by_name(keypoints)

    heart_girth = _dist(kpts["front_girth_top"], kpts["front_girth_bottom"]) * scale_factor
    body_length = _dist(kpts["shoulder_bone"], kpts["pin_bone"]) * scale_factor
    withers_height = _dist(kpts["withers"], kpts["height_bottom"]) * scale_factor
    hip_height = _dist(kpts["pin_bone"], kpts["height_bottom"]) * scale_factor
    h_volume = _dist(kpts["withers"], kpts["pin_bone"]) * scale_factor
    volume_proxy = math.pi * ((heart_girth / 2.0) ** 2) * h_volume
    rear_girth = _dist(kpts["rear_girth_top"], kpts["rear_girth_bottom"]) * scale_factor
    body_height = _dist(kpts["height_top"], kpts["height_bottom"]) * scale_factor

    features: dict[str, float] = {
        "bm_heart_girth": heart_girth,
        "bm_body_length": body_length,
        "bm_withers_height": withers_height,
        "bm_hip_height": hip_height,
        "bm_h_volume": h_volume,
        "bm_volume_proxy": volume_proxy,
        "bm_rear_girth": rear_girth,
        "bm_body_height": body_height,
    }

    for kp_a, kp_b in combinations(CANONICAL_KEYPOINTS, 2):
        features[f"kpd_{kp_a}__{kp_b}"] = _dist(kpts[kp_a], kpts[kp_b]) * scale_factor

    return features


def bm_pixels_to_cm(
    bm_features: dict[str, float],
    training_sticker_cm: float = 4.4,
    reference_radius_px: float = 100.0,
) -> dict[str, float]:
    """Convert normalized-pixel BM distances (where radius = 100 px) to centimetres."""
    px_per_cm = reference_radius_px / (training_sticker_cm / 2.0)
    return {
        "heart_girth": round(bm_features["bm_heart_girth"] / px_per_cm, 1),
        "body_length": round(bm_features["bm_body_length"] / px_per_cm, 1),
        "withers_height": round(bm_features["bm_withers_height"] / px_per_cm, 1),
        "hip_height": round(bm_features["bm_hip_height"] / px_per_cm, 1),
    }


def format_yolo_pose_label(
    keypoints: dict[str, tuple[float, float]],
    bbox_xyxy: tuple[float, float, float, float],
    img_width: int,
    img_height: int,
) -> str:
    """Format one cow instance into a YOLOv8-pose label line using canonical keypoint order."""
    kpts = map_keypoints_by_name(keypoints)
    x1, y1, x2, y2 = bbox_xyxy
    xc = ((x1 + x2) / 2.0) / img_width
    yc = ((y1 + y2) / 2.0) / img_height
    bw = (x2 - x1) / img_width
    bh = (y2 - y1) / img_height

    parts = [f"0 {xc:.6f} {yc:.6f} {bw:.6f} {bh:.6f}"]
    for name in CANONICAL_KEYPOINTS:
        kx, ky = kpts[name]
        parts.append(f"{kx / img_width:.6f} {ky / img_height:.6f} 2")
    return " ".join(parts)


def estimate_silhouette_keypoints(cow_mask: np.ndarray) -> dict[str, tuple[float, float]]:
    """Derive 9 anatomical landmarks from a cow silhouette when neural pose confidence is low."""
    ys, xs = np.where(cow_mask > 0)
    if len(xs) == 0:
        return {name: (0.0, 0.0) for name in CANONICAL_KEYPOINTS}

    x_min, x_max = float(xs.min()), float(xs.max())
    y_min, y_max = float(ys.min()), float(ys.max())
    span_x = max(10.0, x_max - x_min)
    span_y = max(10.0, y_max - y_min)

    # Determine facing direction: head/withers side typically reaches higher (smaller y) at 20%
    left_band = ys[(xs >= x_min + 0.08 * span_x) & (xs <= x_min + 0.25 * span_x)]
    right_band = ys[(xs >= x_max - 0.25 * span_x) & (xs <= x_max - 0.08 * span_x)]
    facing_left = (float(left_band.min()) if len(left_band) else y_min) <= (
        float(right_band.min()) if len(right_band) else y_min
    )

    def _x_at(frac_from_front: float) -> float:
        return (
            (x_min + frac_from_front * span_x)
            if facing_left
            else (x_max - frac_from_front * span_x)
        )

    def _col_span(x_val: float, max_y_frac: float = 0.72) -> tuple[float, float]:
        band = np.abs(xs - x_val) <= max(3.0, 0.025 * span_x)
        col_y = ys[band & (ys <= y_min + max_y_frac * span_y)]
        if len(col_y) == 0:
            col_y = ys[band]
        if len(col_y) == 0:
            return (y_min + 0.18 * span_y, y_min + 0.65 * span_y)
        return (float(np.percentile(col_y, 3)), float(np.percentile(col_y, 97)))

    # Trunk torso starts aft of the head/ears (~34%-38% of full silhouette span).
    x_sh = _x_at(0.28)
    x_wt = _x_at(0.38)
    x_fg = _x_at(0.42)
    x_rg = _x_at(0.70)
    x_ht = _x_at(0.72)
    x_pin = _x_at(0.87)

    wt_top, _ = _col_span(x_wt)
    fg_top, fg_bot = _col_span(x_fg)
    rg_top, rg_bot = _col_span(x_rg)
    ht_top, _ = _col_span(x_ht)
    pin_top, pin_bot = _col_span(x_pin, max_y_frac=0.60)
    sh_top, sh_bot = _col_span(x_sh, max_y_frac=0.68)

    return {
        "withers": (x_wt, wt_top),
        "pin_bone": (x_pin, 0.65 * pin_top + 0.35 * pin_bot),
        "shoulder_bone": (x_sh, 0.45 * sh_top + 0.55 * sh_bot),
        "front_girth_top": (x_fg, fg_top),
        "front_girth_bottom": (x_fg, fg_bot),
        "rear_girth_top": (x_rg, rg_top),
        "rear_girth_bottom": (x_rg, rg_bot),
        "height_top": (x_ht, ht_top),
        "height_bottom": (x_ht, float(np.percentile(ys, 99))),
    }
