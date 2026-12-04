"""Unit tests for pose keypoint mapping, BM measurements, KPD, and YOLO formatting."""

from __future__ import annotations

import math

import pytest

from cattle_weight.pipeline.pose_utils import (
    CANONICAL_KEYPOINTS,
    bm_pixels_to_cm,
    extract_pose_features,
    format_yolo_pose_label,
)


def _synthetic_cow_keypoints() -> dict[str, tuple[float, float]]:
    return {
        "withers": (100.0, 50.0),
        "pin_bone": (220.0, 50.0),
        "shoulder_bone": (80.0, 100.0),
        "front_girth_top": (120.0, 50.0),
        "front_girth_bottom": (120.0, 130.0),
        "rear_girth_top": (190.0, 55.0),
        "rear_girth_bottom": (190.0, 125.0),
        "height_top": (100.0, 50.0),
        "height_bottom": (100.0, 200.0),
    }


def test_pose_features_count_and_known_distances() -> None:
    kpts = _synthetic_cow_keypoints()
    feats = extract_pose_features(kpts, scale_factor=1.0)
    assert len(feats) == 44  # 8 BM + 36 KPD
    assert feats["bm_heart_girth"] == pytest.approx(80.0)
    assert feats["bm_withers_height"] == pytest.approx(150.0)
    assert feats["bm_h_volume"] == pytest.approx(120.0)
    assert feats["bm_volume_proxy"] == pytest.approx(math.pi * (40.0**2) * 120.0)


def test_pose_features_scale_and_name_aliases() -> None:
    # Swapped dictionary insertion order and mixed aliases (simulating B3 vs B4 JSON)
    aliased = {
        "Ground Line": (100.0, 200.0),
        "Pin Bone": (220.0, 50.0),
        "Withers": (100.0, 50.0),
        "Shoulder Bone": (80.0, 100.0),
        "heart girth bottom": (120.0, 130.0),
        "heart girth top": (120.0, 50.0),
        "rear-girth-bottom": (190.0, 125.0),
        "rear-girth-top": (190.0, 55.0),
        "top height": (100.0, 50.0),
    }
    f1 = extract_pose_features(_synthetic_cow_keypoints(), scale_factor=1.0)
    f2 = extract_pose_features(aliased, scale_factor=2.0)

    assert f2["bm_heart_girth"] == pytest.approx(f1["bm_heart_girth"] * 2.0)
    assert f2["bm_volume_proxy"] == pytest.approx(f1["bm_volume_proxy"] * 8.0)
    assert f2["kpd_withers__pin_bone"] == pytest.approx(f1["kpd_withers__pin_bone"] * 2.0)


def test_bm_pixels_to_cm_and_yolo_pose_format() -> None:
    feats = extract_pose_features(_synthetic_cow_keypoints(), scale_factor=1.0)
    cm = bm_pixels_to_cm(feats, training_sticker_cm=4.4)
    # 100 px = 2.2 cm -> 45.4545 px/cm -> 150 px = 3.3 cm
    assert cm["withers_height"] == pytest.approx(3.3, abs=0.1)

    line = format_yolo_pose_label(
        _synthetic_cow_keypoints(),
        bbox_xyxy=(50.0, 40.0, 250.0, 200.0),
        img_width=400,
        img_height=300,
    )
    tokens = line.split()
    assert len(tokens) == 5 + 3 * len(CANONICAL_KEYPOINTS)
    assert tokens[0] == "0"


def test_exact_b3_and_b4_coco_keypoint_names() -> None:
    b3_names = [
        "1_wither",
        "2_pinbone",
        "3_shoulderbone",
        "5_front_girth_bottom",
        "4_front_girth_top",
        "9_Height_bottom",
        "8_Height_top",
        "7_rear_girth_bottom",
        "6_rear_girth_top",
    ]
    b4_names = [
        "1_wither",
        "2_pinbone",
        "3_shoulderbone",
        "4_front_girth_top",
        "5_front_girth_bottom",
        "6_rear_girth_top",
        "7_rear_girth_bottom",
        "8_Height_top",
        "9_Height_bottom",
    ]
    vals = list(_synthetic_cow_keypoints().values())
    b3_dict = {name: vals[i] for i, name in enumerate(b3_names)}
    b4_dict = {name: vals[i] for i, name in enumerate(b4_names)}
    # Mapping by name resolves both swapped B3 and canonical B4 cleanly.
    f_b3 = extract_pose_features(b3_dict, scale_factor=1.0)
    f_b4 = extract_pose_features(b4_dict, scale_factor=1.0)
    assert len(f_b3) == 44 and len(f_b4) == 44
