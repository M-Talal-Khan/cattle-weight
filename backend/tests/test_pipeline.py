"""End-to-end pipeline unit tests with mocked YOLO predictors and synthetic DIP inputs."""

from __future__ import annotations

import cv2
import numpy as np
import pandas as pd
import pytest

from cattle_weight.pipeline.features import (
    extract_2d_mask_features,
    extract_3d_pointcloud_features,
)
from cattle_weight.pipeline.pointcloud import process_depth_to_cleaned_cloud
from cattle_weight.pipeline.pose_utils import extract_pose_features
from cattle_weight.pipeline.predict import (
    CattleWeightPipeline,
    PipelineError,
    _mask_lcc_ratio,
    is_valid_png_base64,
)
from cattle_weight.pipeline.regression import fit_lasso_bundle


def _synthetic_scene() -> tuple[np.ndarray, np.ndarray, dict[str, tuple[float, float]]]:
    img = np.zeros((320, 480, 3), dtype=np.uint8)
    # Cow body rectangle + orange circular sticker on flank
    cv2.rectangle(img, (80, 90), (360, 230), (90, 80, 70), thickness=-1)
    cv2.circle(img, (210, 150), 25, (0, 140, 255), thickness=-1)

    mask = np.zeros((320, 480), dtype=np.uint8)
    cv2.rectangle(mask, (80, 90), (360, 230), 255, thickness=-1)

    keypoints = {
        "withers": (140.0, 90.0),
        "pin_bone": (340.0, 95.0),
        "shoulder_bone": (105.0, 150.0),
        "front_girth_top": (170.0, 90.0),
        "front_girth_bottom": (170.0, 230.0),
        "rear_girth_top": (290.0, 92.0),
        "rear_girth_bottom": (290.0, 228.0),
        "height_top": (140.0, 90.0),
        "height_bottom": (140.0, 270.0),
    }
    return img, mask, keypoints


def _fit_dummy_bundle(
    mask: np.ndarray,
    kpts: dict[str, tuple[float, float]],
    *,
    include_3d: bool = False,
):
    rng = np.random.default_rng(1)
    depth = np.full(mask.shape, 3.2, dtype=np.float32)
    rows = []
    targets = []
    for scale in np.linspace(2.5, 5.5, 40):
        f_mask = extract_2d_mask_features(mask, scale_factor=float(scale))
        f_pose = extract_pose_features(kpts, scale_factor=float(scale))
        row = {**f_mask, **f_pose}
        if include_3d:
            cloud = process_depth_to_cleaned_cloud(depth, mask, focal_length_px=500.0)
            row.update(extract_3d_pointcloud_features(cloud))
        rows.append(row)
        targets.append(0.45 * row["bm_heart_girth"] + rng.normal(0.0, 0.5))
    df = pd.DataFrame(rows)
    bundle, _ = fit_lasso_bundle(df, np.array(targets), model_version="lasso_unit_v1")
    return bundle


def test_pipeline_end_to_end_and_overlay() -> None:
    img, mask, kpts = _synthetic_scene()
    bundle = _fit_dummy_bundle(mask, kpts, include_3d=True)
    depth_map = np.full(mask.shape, 3.2, dtype=np.float32)
    pipeline = CattleWeightPipeline(
        seg_predictor=lambda _: [(mask, (80.0, 90.0, 360.0, 230.0))],
        pose_predictor=lambda _img, _bbox: kpts,
        depth_predictor=lambda _img, _mask: (depth_map, 500.0),
        bundle=bundle,
    )

    out = pipeline.predict_image(img, sticker_diameter_cm=4.4)
    assert out.weight_kg > 50.0
    assert out.sticker["found"] is True
    assert out.model_version == "lasso_unit_v1"
    assert is_valid_png_base64(out.overlay_png_base64)
    assert set(out.measurements_cm.keys()) == {
        "heart_girth",
        "body_length",
        "withers_height",
        "hip_height",
    }


def test_pipeline_raises_sticker_cow_and_multiple_cow_errors() -> None:
    img, mask, kpts = _synthetic_scene()
    bundle = _fit_dummy_bundle(mask, kpts)

    blank = np.zeros_like(img)
    p_ok = CattleWeightPipeline(
        seg_predictor=lambda _: [(mask, (80.0, 90.0, 360.0, 230.0))],
        pose_predictor=lambda _img, _bbox: kpts,
        bundle=bundle,
    )
    with pytest.raises(PipelineError) as exc_sticker:
        p_ok.predict_image(blank, sticker_diameter_cm=4.4)
    assert exc_sticker.value.code == "STICKER_NOT_FOUND"

    p_no_cow = CattleWeightPipeline(
        seg_predictor=lambda _: [],
        pose_predictor=lambda _img, _bbox: kpts,
        bundle=bundle,
    )
    with pytest.raises(PipelineError) as exc_cow:
        p_no_cow.predict_image(img, sticker_diameter_cm=4.4)
    assert exc_cow.value.code == "COW_NOT_FOUND"

    p_two_cows = CattleWeightPipeline(
        seg_predictor=lambda _: [
            (mask, (80.0, 90.0, 360.0, 230.0)),
            (mask.copy(), (10.0, 10.0, 200.0, 200.0)),
        ],
        pose_predictor=lambda _img, _bbox: kpts,
        bundle=bundle,
    )
    with pytest.raises(PipelineError) as exc_multi:
        p_two_cows.predict_image(img, sticker_diameter_cm=4.4)
    assert exc_multi.value.code == "MULTIPLE_COWS"


def test_detect_sticker_preview_then_approved_predict() -> None:
    img, mask, kpts = _synthetic_scene()
    bundle = _fit_dummy_bundle(mask, kpts)
    pipeline = CattleWeightPipeline(
        seg_predictor=lambda _: [(mask, (80.0, 90.0, 360.0, 230.0))],
        pose_predictor=lambda _img, _bbox: kpts,
        bundle=bundle,
    )
    preview = pipeline.detect_sticker_preview(img, sticker_diameter_cm=4.4)
    assert preview.sticker["found"] is True
    assert is_valid_png_base64(preview.preview_png_base64)

    out = pipeline.predict_image(img, sticker_diameter_cm=4.4, verified_sticker=preview.sticker_obj)
    assert out.weight_kg > 50.0
    assert out.sticker["radius_px"] == preview.sticker["radius_px"]


def test_mask_lcc_ratio_detects_fragmented_vs_solid_silhouette() -> None:
    solid = np.zeros((240, 360), dtype=np.uint8)
    cv2.rectangle(solid, (40, 50), (300, 190), 255, thickness=-1)
    assert _mask_lcc_ratio(solid) > 0.96

    fragmented = np.zeros((240, 360), dtype=np.uint8)
    cv2.rectangle(fragmented, (120, 50), (300, 180), 255, thickness=-1)
    cv2.rectangle(fragmented, (25, 65), (90, 125), 255, thickness=-1)
    assert _mask_lcc_ratio(fragmented) < 0.90


def test_pipeline_memory_mode_on_demand_offloads_vs_keep_loaded() -> None:
    img, mask, kpts = _synthetic_scene()
    depth_map = np.full(mask.shape, 3.2, dtype=np.float32)

    class _Stub3DBundle:
        selected_features = ["sdcpc3d_mean", "bm_heart_girth"]
        training_sticker_cm = 4.4
        model_version = "stub_3d_v1"

        def predict_row(self, feature_dict: dict[str, float]) -> float:
            return 200.0 + float(feature_dict["sdcpc3d_mean"])

    class _TrackedPredictor:
        def __init__(self, name: str, fn):
            self.name = name
            self.fn = fn
            self.loaded = False
            self.unload_calls = 0

        def ensure_loaded(self) -> None:
            self.loaded = True

        def loaded_names(self) -> list[str]:
            return [self.name] if self.loaded else []

        def unload(self, *, force: bool = False) -> bool:
            _ = force
            was = self.loaded
            self.loaded = False
            self.unload_calls += 1
            return was

        def __call__(self, *args, **kwargs):
            self.ensure_loaded()
            return self.fn(*args, **kwargs)

    seg = _TrackedPredictor("seg", lambda _img: [(mask, (80.0, 90.0, 360.0, 230.0))])
    pose = _TrackedPredictor("pose", lambda _img, _bbox: kpts)
    depth = _TrackedPredictor("depth_pro", lambda _img, _mask: (depth_map, 500.0))

    pipeline = CattleWeightPipeline(
        seg_predictor=seg,
        pose_predictor=pose,
        depth_predictor=depth,
        bundle=_Stub3DBundle(),  # type: ignore[arg-type]
        memory_mode="on_demand",
    )

    pipeline.predict_image(img, sticker_diameter_cm=4.4)
    assert pipeline.loaded_model_names() == []
    assert seg.unload_calls >= 1 and pose.unload_calls >= 1 and depth.unload_calls >= 1

    # Batch queue hold: models stay loaded while hold_models=True, then offload on last item
    pipeline.predict_image(img, sticker_diameter_cm=4.4, hold_models=True)
    assert set(pipeline.loaded_model_names()) == {"seg", "pose", "depth_pro"}
    pipeline.predict_image(img, sticker_diameter_cm=4.4, hold_models=False)
    assert pipeline.loaded_model_names() == []

    pipeline.set_memory_mode("keep_loaded")
    pipeline.predict_image(img, sticker_diameter_cm=4.4)
    assert set(pipeline.loaded_model_names()) == {"seg", "pose", "depth_pro"}

    status = pipeline.set_memory_mode("on_demand")
    assert status["memory_mode"] == "on_demand"
    assert status["loaded_models"] == []


def test_pipeline_cancel_event_aborts_before_remaining_stages() -> None:
    import threading

    from cattle_weight.pipeline.predict import PredictionCancelledError

    img, mask, kpts = _synthetic_scene()
    bundle = _fit_dummy_bundle(mask, kpts)
    ev = threading.Event()
    called_pose = False

    def _seg_and_cancel(_img: np.ndarray):
        ev.set()
        return [(mask, (80.0, 90.0, 360.0, 230.0))]

    def _pose(_img: np.ndarray, _bbox: tuple[float, float, float, float]):
        nonlocal called_pose
        called_pose = True
        return kpts

    pipeline = CattleWeightPipeline(
        seg_predictor=_seg_and_cancel,
        pose_predictor=_pose,
        bundle=bundle,
    )
    with pytest.raises(PredictionCancelledError):
        pipeline.predict_image(img, sticker_diameter_cm=4.4, cancel_event=ev)
    assert called_pose is False



