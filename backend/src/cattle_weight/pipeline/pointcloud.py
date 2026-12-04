"""Depth Pro 3D point cloud projection, 2% downsampling, and Otsu z-cleaning (DIP)."""

from __future__ import annotations

import cv2
import numpy as np


def depth_to_point_cloud(
    depth_map: np.ndarray,
    cow_mask: np.ndarray,
    focal_length_px: float,
) -> np.ndarray:
    """Project masked cow pixels from depth (m) to 3D camera coordinates using pinhole model.

    Applies z-axis inversion and shift so the nearest cow point sits at z = 0.0 and
    points deeper along the body are negative along z.
    """
    if depth_map.shape[:2] != cow_mask.shape[:2]:
        raise ValueError("depth_map and cow_mask must share height and width.")
    if focal_length_px <= 0:
        raise ValueError("focal_length_px must be positive.")

    h, w = depth_map.shape[:2]
    cx, cy = w / 2.0, h / 2.0
    ys, xs = np.where((cow_mask > 0) & np.isfinite(depth_map) & (depth_map > 0))
    if ys.size == 0:
        raise ValueError("No valid foreground depth pixels inside cow_mask.")

    d = depth_map[ys, xs].astype(np.float64)
    x = (xs.astype(np.float64) - cx) * d / float(focal_length_px)
    y = (ys.astype(np.float64) - cy) * d / float(focal_length_px)

    # Invert z so camera-facing surface is near 0 and far background noise is negative.
    d_nearest = float(np.min(d))
    z = -(d - d_nearest)
    return np.column_stack([x, y, z])


def downsample_point_cloud(
    points_xyz: np.ndarray,
    fraction: float = 0.02,
    min_points: int = 128,
    seed: int = 42,
) -> np.ndarray:
    """Downsample point cloud to `fraction` of points (at least `min_points` if available)."""
    n = len(points_xyz)
    if n == 0:
        return points_xyz
    target = min(n, max(min_points, int(round(n * fraction))))
    if target >= n:
        return points_xyz
    rng = np.random.default_rng(seed)
    idx = rng.choice(n, size=target, replace=False)
    return points_xyz[np.sort(idx)]


def otsu_clean_point_cloud(points_xyz: np.ndarray) -> np.ndarray:
    """Remove far-background depth noise using Otsu thresholding on the z-histogram."""
    if len(points_xyz) < 16:
        return points_xyz

    z = points_xyz[:, 2]
    z_min, z_max = float(np.min(z)), float(np.max(z))
    if z_max - z_min < 1e-6:
        return points_xyz

    # Quantize z -> [0, 255] so Otsu separates foreground cow from far outliers.
    z_u8 = np.clip(np.round((z - z_min) / (z_max - z_min) * 255.0), 0, 255).astype(np.uint8)
    _, fg_mask = cv2.threshold(z_u8.reshape(-1, 1), 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)

    # cv2.THRESH_BINARY marks z_u8 > thresh (foreground near z = 0) as 255, dropping far outliers.
    cleaned = points_xyz[fg_mask.ravel() > 0]
    if len(cleaned) < 16:
        return points_xyz
    return cleaned


def process_depth_to_cleaned_cloud(
    depth_map: np.ndarray,
    cow_mask: np.ndarray,
    focal_length_px: float,
    *,
    downsample_fraction: float = 0.02,
    seed: int = 42,
) -> np.ndarray:
    """Full Step-4 DIP pipeline: pinhole projection -> 2% downsampling -> Otsu z-cleaning."""
    cloud = depth_to_point_cloud(depth_map, cow_mask, focal_length_px)
    down = downsample_point_cloud(cloud, fraction=downsample_fraction, seed=seed)
    return otsu_clean_point_cloud(down)
