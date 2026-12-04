"""Synthetic shape tests with known analytical values for 2D DIP features."""

from __future__ import annotations

import math

import cv2
import numpy as np
import pytest

from cattle_weight.pipeline.features import (
    extract_2d_mask_features,
    extract_3d_pointcloud_features,
)


def test_2d_features_on_synthetic_circle() -> None:
    mask = np.zeros((300, 300), dtype=np.uint8)
    radius = 60
    cv2.circle(mask, center=(150, 150), radius=radius, color=255, thickness=-1)

    feats = extract_2d_mask_features(mask, scale_factor=1.0)
    assert len(feats) == 34
    assert feats["ch_solidity"] == pytest.approx(1.0, abs=0.03)
    assert feats["sdcpc_mean"] == pytest.approx(float(radius), abs=2.0)
    assert feats["sdcpc_std"] < 2.0
    assert feats["bc_perimeter"] == pytest.approx(2.0 * math.pi * radius, rel=0.08)


def test_2d_features_on_synthetic_rectangle_and_scale_invariance() -> None:
    mask = np.zeros((300, 400), dtype=np.uint8)
    # 120 x 60 filled rectangle
    cv2.rectangle(mask, (50, 80), (169, 139), color=255, thickness=-1)

    f1 = extract_2d_mask_features(mask, scale_factor=1.0)
    f2 = extract_2d_mask_features(mask, scale_factor=2.5)

    assert f1["bc_bbox_width"] == pytest.approx(120.0, abs=1.0)
    assert f1["bc_bbox_height"] == pytest.approx(60.0, abs=1.0)
    assert f1["bc_perimeter"] == pytest.approx(2.0 * (119.0 + 59.0), abs=3.0)
    assert f1["ch_solidity"] == pytest.approx(1.0, abs=1e-3)

    # Scaling by s=2.5 scales lengths by 2.5 and areas by 2.5^2; invariants stay fixed.
    assert f2["bc_perimeter"] == pytest.approx(f1["bc_perimeter"] * 2.5, rel=1e-6)
    assert f2["sdcpc_mean"] == pytest.approx(f1["sdcpc_mean"] * 2.5, rel=1e-6)
    assert f2["ch_area"] == pytest.approx(f1["ch_area"] * (2.5**2), rel=1e-6)
    assert f2["ch_solidity"] == pytest.approx(f1["ch_solidity"], rel=1e-6)
    assert f2["hm_1"] == pytest.approx(f1["hm_1"], rel=1e-6)
    assert f2["bas_mean"] == pytest.approx(f1["bas_mean"], rel=1e-6)
    assert f2["ccs_mean"] == pytest.approx(f1["ccs_mean"], rel=1e-6)


def test_2d_features_rejects_empty_mask() -> None:
    empty = np.zeros((64, 64), dtype=np.uint8)
    with pytest.raises(ValueError, match="no foreground contour"):
        extract_2d_mask_features(empty)


def test_3d_features_on_synthetic_box_point_cloud() -> None:
    # Dense 1.0 x 0.5 x 0.4 m box surface/grid -> known hull volume = 0.20 m^3, area = 2.2 m^2
    xs = np.linspace(-0.5, 0.5, 10)
    ys = np.linspace(-0.25, 0.25, 10)
    zs = np.linspace(-0.4, 0.0, 8)
    gx, gy, gz = np.meshgrid(xs, ys, zs)
    pts = np.column_stack([gx.ravel(), gy.ravel(), gz.ravel()])

    feats = extract_3d_pointcloud_features(pts)
    assert len(feats) == 24
    assert feats["ch3d_volume"] == pytest.approx(0.20, rel=1e-2)
    assert feats["ch3d_surface_area"] == pytest.approx(2.20, rel=1e-2)
    assert feats["ch3d_solidity_xy"] == pytest.approx(1.0, abs=0.05)
    assert feats["sdcpc3d_max"] > feats["sdcpc3d_mean"] > 0.0
