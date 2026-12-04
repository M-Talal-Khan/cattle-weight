"""Unit tests for Depth Pro pinhole projection, downsampling, and Otsu z-cleaning."""

from __future__ import annotations

import numpy as np
import pytest

from cattle_weight.pipeline.pointcloud import (
    depth_to_point_cloud,
    downsample_point_cloud,
    otsu_clean_point_cloud,
    process_depth_to_cleaned_cloud,
)


def test_depth_to_point_cloud_normalizes_nearest_z_to_zero() -> None:
    depth = np.full((100, 120), 4.0, dtype=np.float32)
    depth[40:60, 50:70] = 3.0
    mask = np.zeros((100, 120), dtype=np.uint8)
    mask[30:70, 40:80] = 255

    pts = depth_to_point_cloud(depth, mask, focal_length_px=500.0)
    assert pts.shape[1] == 3
    assert np.max(pts[:, 2]) == pytest.approx(0.0, abs=1e-6)
    assert np.min(pts[:, 2]) == pytest.approx(-1.0, abs=1e-6)


def test_otsu_clean_removes_far_background_cluster() -> None:
    rng = np.random.default_rng(123)
    cow_pts = rng.normal(loc=[0.0, 0.0, -0.25], scale=[0.3, 0.2, 0.08], size=(400, 3))
    cow_pts[:, 2] = np.clip(cow_pts[:, 2], -0.5, 0.0)
    bg_noise = rng.normal(loc=[0.0, 0.0, -6.5], scale=[0.5, 0.5, 0.4], size=(80, 3))
    combined = np.vstack([cow_pts, bg_noise])

    cleaned = otsu_clean_point_cloud(combined)
    assert len(cleaned) >= 350
    assert np.min(cleaned[:, 2]) > -2.0


def test_process_depth_to_cleaned_cloud_downsamples_and_cleans() -> None:
    depth = np.full((200, 200), 3.2, dtype=np.float32)
    # Inject small far-noise strip inside mask edges
    depth[20:30, 20:180] = 10.0
    mask = np.zeros((200, 200), dtype=np.uint8)
    mask[20:180, 20:180] = 255

    cleaned = process_depth_to_cleaned_cloud(depth, mask, focal_length_px=600.0)
    down = downsample_point_cloud(np.zeros((25600, 3)), fraction=0.02)
    assert len(down) == 512
    assert len(cleaned) < len(down)
    assert np.min(cleaned[:, 2]) > -1.0
