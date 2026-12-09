"""Stub and production inference orchestration for cattle weight estimation."""

from __future__ import annotations

import base64
import ctypes
import gc
import sys
import threading
import time
from collections.abc import Callable
from contextlib import suppress
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Literal

import cv2
import numpy as np

from cattle_weight.pipeline.features import (
    extract_2d_mask_features,
    extract_3d_pointcloud_features,
)
from cattle_weight.pipeline.pointcloud import process_depth_to_cleaned_cloud
from cattle_weight.pipeline.pose_utils import (
    bm_pixels_to_cm,
    estimate_silhouette_keypoints,
    extract_pose_features,
    keypoints_array_to_dict,
)
from cattle_weight.pipeline.regression import RegressionBundle, load_bundle
from cattle_weight.pipeline.sticker import StickerDetection, detect_sticker

# Valid 1x1 transparent PNG so mobile clients can decode the stub overlay safely.
_STUB_OVERLAY_PNG_BASE64 = (
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
)


class PipelineError(Exception):
    """Domain error raised when sticker or cow detection fails on an input image."""

    def __init__(self, code: str, message: str) -> None:
        super().__init__(message)
        self.code = code
        self.message = message


class PredictionCancelledError(PipelineError):
    """Raised when an in-flight inference request is cancelled by the user or client disconnect."""

    def __init__(self, message: str = "Prediction cancelled by user.") -> None:
        super().__init__("CANCELLED", message)


def _check_cancel(cancel_event: threading.Event | None) -> None:
    if cancel_event is not None and cancel_event.is_set():
        raise PredictionCancelledError()


@dataclass(frozen=True)
class StickerPreviewOutput:
    """Fast Step-1 sticker verification payload ('Calculating dimensions...' before predicting)."""

    sticker_obj: StickerDetection
    sticker: dict[str, float | bool]
    preview_png_base64: str
    timing_ms: dict[str, int]


@dataclass(frozen=True)
class PredictionOutput:
    """Container matching the /api/v1/predict response payload."""

    weight_kg: float
    sticker: dict[str, float | bool]
    measurements_cm: dict[str, float]
    overlay_png_base64: str
    timing_ms: dict[str, int]
    model_version: str


# Backwards-compatible alias for earlier stub imports.
StubPrediction = PredictionOutput

SegInstance = tuple[np.ndarray, tuple[float, float, float, float]]
SegPredictor = Callable[[np.ndarray], list[SegInstance]]
PosePredictor = Callable[
    [np.ndarray, tuple[float, float, float, float]], dict[str, tuple[float, float]]
]
DepthPredictor = Callable[[np.ndarray, np.ndarray], tuple[np.ndarray, float]]
MemoryMode = Literal["on_demand", "keep_loaded"]


def get_process_ram_mb() -> float:
    """Return current process resident/working-set RAM usage in megabytes (zero external deps)."""
    if sys.platform == "win32":
        try:
            from ctypes import wintypes

            class _ProcessMemoryCounters(ctypes.Structure):
                _fields_ = [
                    ("cb", wintypes.DWORD),
                    ("PageFaultCount", wintypes.DWORD),
                    ("PeakWorkingSetSize", ctypes.c_size_t),
                    ("WorkingSetSize", ctypes.c_size_t),
                    ("QuotaPeakPagedPoolUsage", ctypes.c_size_t),
                    ("QuotaPagedPoolUsage", ctypes.c_size_t),
                    ("QuotaPeakNonPagedPoolUsage", ctypes.c_size_t),
                    ("QuotaNonPagedPoolUsage", ctypes.c_size_t),
                    ("PagefileUsage", ctypes.c_size_t),
                    ("PeakPagefileUsage", ctypes.c_size_t),
                ]

            k32 = ctypes.windll.kernel32  # type: ignore[attr-defined]
            k32.GetCurrentProcess.restype = wintypes.HANDLE
            k32.K32GetProcessMemoryInfo.argtypes = [
                wintypes.HANDLE,
                ctypes.POINTER(_ProcessMemoryCounters),
                wintypes.DWORD,
            ]
            k32.K32GetProcessMemoryInfo.restype = wintypes.BOOL
            counters = _ProcessMemoryCounters()
            counters.cb = ctypes.sizeof(_ProcessMemoryCounters)
            if k32.K32GetProcessMemoryInfo(
                k32.GetCurrentProcess(), ctypes.byref(counters), counters.cb
            ):
                return round(float(counters.WorkingSetSize) / (1024.0 * 1024.0), 1)
        except Exception:
            return 0.0
    else:
        with suppress(Exception):
            for line in Path("/proc/self/status").read_text(encoding="utf-8").splitlines():
                if line.startswith("VmRSS:"):
                    kb = float(line.split()[1])
                    return round(kb / 1024.0, 1)
    return 0.0


def release_torch_memory() -> None:
    """Collect garbage and ask PyTorch/OS allocators to reclaim freed model memory."""
    gc.collect()
    with suppress(Exception):
        import torch

        if torch.cuda.is_available():
            torch.cuda.empty_cache()
            torch.cuda.ipc_collect()
    if sys.platform == "win32":
        with suppress(Exception):
            k32 = ctypes.windll.kernel32  # type: ignore[attr-defined]
            k32.SetProcessWorkingSetSize(k32.GetCurrentProcess(), -1, -1)
    elif sys.platform.startswith("linux"):
        with suppress(Exception):
            ctypes.CDLL("libc.so.6").malloc_trim(0)


def predict_stub(sticker_diameter_cm: float, model_version: str = "stub_v0") -> PredictionOutput:
    """Return a deterministic fake weight response matching the production schema."""
    reference_cm = 4.4
    scale_factor = round(100.0 * (sticker_diameter_cm / reference_cm) / 30.0, 2)
    return PredictionOutput(
        weight_kg=268.4,
        sticker={
            "found": True,
            "radius_px": 30.0,
            "scale_factor": scale_factor,
        },
        measurements_cm={
            "heart_girth": 148.2,
            "body_length": 128.5,
            "withers_height": 112.0,
            "hip_height": 115.3,
        },
        overlay_png_base64=_STUB_OVERLAY_PNG_BASE64,
        timing_ms={
            "sticker": 1,
            "segmentation": 1,
            "pose": 1,
            "depth": 0,
            "features": 1,
            "regression": 1,
        },
        model_version=model_version,
    )


def is_valid_png_base64(payload: str) -> bool:
    """Verify that a base64 string decodes to a PNG signature."""
    try:
        raw = base64.b64decode(payload, validate=True)
    except Exception:
        return False
    return raw.startswith(b"\x89PNG\r\n\x1a\n")


def has_trained_models(models_dir: Path) -> bool:
    """Return True if all trained artifacts required for real inference exist."""
    return (
        (models_dir / "seg_best.pt").is_file()
        and (models_dir / "pose_best.pt").is_file()
        and (models_dir / "regression_bundle.joblib").is_file()
    )


def _bundle_needs_3d(bundle: RegressionBundle) -> bool:
    prefixes = ("sdcpc3d_", "ch3d_", "bas3d_", "ccs3d_")
    return any(feat.startswith(prefixes) for feat in bundle.selected_features)


def _render_overlay_png_base64(
    image_bgr: np.ndarray,
    cow_mask: np.ndarray,
    sticker_center: tuple[float, float] | None,
    sticker_radius_px: float,
    keypoints: dict[str, tuple[float, float]],
) -> str:
    """Render segmentation contour, sticker circle, and anatomical measurements as base64 PNG."""
    canvas = image_bgr.copy()
    mask_bool = cow_mask > 0
    # Cool blue tint (BGR) so the cow's yellow sticker and magenta measurement lines stand out.
    blue_tint = np.zeros_like(canvas)
    blue_tint[:, :] = (230, 110, 30)
    canvas[mask_bool] = cv2.addWeighted(canvas, 0.76, blue_tint, 0.24, 0)[mask_bool]

    contours, _ = cv2.findContours(
        mask_bool.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE
    )
    if contours:
        cv2.drawContours(canvas, contours, -1, (255, 160, 40), 2)

    if sticker_center is not None and sticker_radius_px > 0:
        cx, cy = int(round(sticker_center[0])), int(round(sticker_center[1]))
        cv2.circle(canvas, (cx, cy), max(2, int(round(sticker_radius_px))), (0, 255, 0), 3)

    line_pairs = [
        ("withers", "pin_bone"),
        ("shoulder_bone", "pin_bone"),
        ("front_girth_top", "front_girth_bottom"),
        ("rear_girth_top", "rear_girth_bottom"),
        ("height_top", "height_bottom"),
    ]
    for a, b in line_pairs:
        if a in keypoints and b in keypoints:
            pa = (int(round(keypoints[a][0])), int(round(keypoints[a][1])))
            pb = (int(round(keypoints[b][0])), int(round(keypoints[b][1])))
            # Skip drawing misleading lines if Ultralytics zeroed a low-conf keypoint to (0, 0).
            if pa == (0, 0) or pb == (0, 0):
                continue
            cv2.line(canvas, pa, pb, (255, 0, 255), 2)

    for pt in keypoints.values():
        px, py = int(round(pt[0])), int(round(pt[1]))
        if (px, py) == (0, 0):
            continue
        cv2.circle(canvas, (px, py), 5, (255, 255, 255), -1)
        cv2.circle(canvas, (px, py), 3, (0, 0, 255), -1)

    h, w = canvas.shape[:2]
    if w > 800:
        scale = 800.0 / w
        canvas = cv2.resize(
            canvas, (800, max(1, int(round(h * scale)))), interpolation=cv2.INTER_AREA
        )

    ok, encoded = cv2.imencode(".png", canvas)
    if not ok:
        return _STUB_OVERLAY_PNG_BASE64
    return base64.b64encode(encoded.tobytes()).decode("ascii")


def _mask_lcc_ratio(mask: np.ndarray) -> float:
    """Return largest-contour area / foreground pixel count (1.0 = cohesive, <0.95 = fragmented)."""
    mask_u8 = (mask > 0).astype(np.uint8)
    total = int(np.count_nonzero(mask_u8))
    if total == 0:
        return 0.0
    contours, _ = cv2.findContours(mask_u8, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return 0.0
    largest = max(float(cv2.contourArea(c)) for c in contours)
    return largest / float(total)


def _extract_seg_candidates(
    results: list[object],
    target_cls: int,
    hw: tuple[int, int],
) -> list[tuple[np.ndarray, tuple[float, float, float, float], float]]:
    if not results:
        return []
    res = results[0]
    masks_obj = getattr(res, "masks", None)
    boxes_obj = getattr(res, "boxes", None)
    if masks_obj is None or boxes_obj is None:
        return []
    masks_np = masks_obj.data.cpu().numpy()
    boxes_np = boxes_obj.xyxy.cpu().numpy()
    confs_np = boxes_obj.conf.cpu().numpy()
    classes_np = boxes_obj.cls.cpu().numpy().astype(int)
    h, w = hw
    out: list[tuple[np.ndarray, tuple[float, float, float, float], float]] = []
    for idx, cls_id in enumerate(classes_np):
        if cls_id != target_cls:
            continue
        mask = (masks_np[idx] > 0.5).astype(np.uint8)
        if mask.shape[:2] != (h, w):
            mask = cv2.resize(mask, (w, h), interpolation=cv2.INTER_NEAREST)
        x1, y1, x2, y2 = (float(v) for v in boxes_np[idx])
        out.append((mask, (x1, y1, x2, y2), float(confs_np[idx])))
    return out


class _ManagedYoloSegPredictor:
    """Lazy-loadable & offloadable YOLOv8 segmentation wrapper with COCO cow fallback."""

    def __init__(self, weights_path: Path, *, preload: bool = False) -> None:
        self.weights_path = weights_path
        self.coco_path = weights_path.parent / "yolov8s-seg.pt"
        self._lock = threading.RLock()
        self._active_calls = 0
        self._model: object | None = None
        self._coco_model: object | None = None
        self._coco_attempted = False
        if preload:
            self.ensure_loaded()

    def ensure_loaded(self) -> object:
        from ultralytics import YOLO

        with self._lock:
            if self._model is None:
                self._model = YOLO(str(self.weights_path))
            return self._model

    def _get_coco_model(self) -> object | None:
        from ultralytics import YOLO

        with self._lock:
            if not self._coco_attempted:
                try:
                    self._coco_model = YOLO(str(self.coco_path))
                except Exception:
                    self._coco_model = None
                self._coco_attempted = True
            return self._coco_model

    def loaded_names(self) -> list[str]:
        with self._lock:
            names: list[str] = []
            if self._model is not None:
                names.append("seg")
            if self._coco_model is not None:
                names.append("coco_seg")
            return names

    def unload(self, *, force: bool = False) -> bool:
        with self._lock:
            if self._active_calls > 0 and not force:
                return False
            had = self._model is not None or self._coco_model is not None
            self._model = None
            self._coco_model = None
            self._coco_attempted = False
        if had:
            release_torch_memory()
        return had

    def __call__(self, image_bgr: np.ndarray) -> list[SegInstance]:
        hw = (image_bgr.shape[0], image_bgr.shape[1])
        with self._lock:
            self._active_calls += 1
        try:
            with self._lock:
                model = self.ensure_loaded()
                res_primary = model.predict(  # type: ignore[attr-defined]
                    image_bgr, retina_masks=True, verbose=False
                )
            primary = _extract_seg_candidates(res_primary, target_cls=0, hw=hw)

            p_conf, p_qual = 0.0, 0.0
            if primary:
                top_p = max(primary, key=lambda item: int(np.count_nonzero(item[0])))
                p_conf = top_p[2]
                p_qual = _mask_lcc_ratio(top_p[0])
                if p_conf >= 0.80 and p_qual >= 0.96:
                    return [(m, bx) for m, bx, _ in primary]

            with self._lock:
                coco_model = self._get_coco_model()
                res_coco = (
                    coco_model.predict(  # type: ignore[attr-defined]
                        image_bgr, classes=[19], conf=0.15, retina_masks=True, verbose=False
                    )
                    if coco_model is not None
                    else []
                )
            coco = _extract_seg_candidates(res_coco, target_cls=19, hw=hw)
            if coco:
                top_c = max(coco, key=lambda item: int(np.count_nonzero(item[0])))
                c_score = top_c[2] * _mask_lcc_ratio(top_c[0])
                if not primary or c_score >= (p_conf * p_qual * 0.92):
                    return [(m, bx) for m, bx, _ in coco]

            if not primary and coco_model is None:
                with self._lock:
                    model = self.ensure_loaded()
                    res_low = model.predict(  # type: ignore[attr-defined]
                        image_bgr, conf=0.02, retina_masks=True, verbose=False
                    )
                primary = _extract_seg_candidates(res_low, target_cls=0, hw=hw)

            return [(m, bx) for m, bx, _ in primary]
        finally:
            with self._lock:
                self._active_calls = max(0, self._active_calls - 1)


def _build_yolo_seg_predictor(
    weights_path: Path, *, preload: bool = True
) -> _ManagedYoloSegPredictor:
    return _ManagedYoloSegPredictor(weights_path, preload=preload)


def _box_iou(a: tuple[float, float, float, float], b: tuple[float, float, float, float]) -> float:
    ix1, iy1 = max(a[0], b[0]), max(a[1], b[1])
    ix2, iy2 = min(a[2], b[2]), min(a[3], b[3])
    inter = max(0.0, ix2 - ix1) * max(0.0, iy2 - iy1)
    if inter <= 0.0:
        return 0.0
    area_a = max(0.0, a[2] - a[0]) * max(0.0, a[3] - a[1])
    area_b = max(0.0, b[2] - b[0]) * max(0.0, b[3] - b[1])
    return inter / max(area_a + area_b - inter, 1e-6)


class _ManagedYoloPosePredictor:
    """Lazy-loadable & offloadable YOLOv8 anatomical pose predictor."""

    def __init__(self, weights_path: Path, *, preload: bool = False) -> None:
        self.weights_path = weights_path
        self._lock = threading.RLock()
        self._active_calls = 0
        self._model: object | None = None
        if preload:
            self.ensure_loaded()

    def ensure_loaded(self) -> object:
        from ultralytics import YOLO

        with self._lock:
            if self._model is None:
                self._model = YOLO(str(self.weights_path))
            return self._model

    def loaded_names(self) -> list[str]:
        with self._lock:
            return ["pose"] if self._model is not None else []

    def unload(self, *, force: bool = False) -> bool:
        with self._lock:
            if self._active_calls > 0 and not force:
                return False
            had = self._model is not None
            self._model = None
        if had:
            release_torch_memory()
        return had

    def __call__(
        self,
        image_bgr: np.ndarray,
        bbox_xyxy: tuple[float, float, float, float],
    ) -> dict[str, tuple[float, float]]:
        with self._lock:
            self._active_calls += 1
        try:
            with self._lock:
                model = self.ensure_loaded()
                results = model.predict(  # type: ignore[attr-defined]
                    image_bgr, conf=0.01, verbose=False
                )
            if not results or results[0].keypoints is None or len(results[0].keypoints.xy) == 0:
                h, w = image_bgr.shape[:2]
                x1, y1, x2, y2 = bbox_xyxy
                pad_x, pad_y = 0.15 * (x2 - x1), 0.15 * (y2 - y1)
                cx1, cy1 = max(0, int(x1 - pad_x)), max(0, int(y1 - pad_y))
                cx2, cy2 = min(w, int(x2 + pad_x)), min(h, int(y2 + pad_y))
                crop = image_bgr[cy1:cy2, cx1:cx2]
                with self._lock:
                    model = self.ensure_loaded()
                    c_res = (
                        model.predict(crop, conf=0.001, verbose=False)  # type: ignore[attr-defined]
                        if crop.size > 0
                        else []
                    )
                if not c_res or c_res[0].keypoints is None or len(c_res[0].keypoints.xy) == 0:
                    raise PipelineError(
                        "COW_NOT_FOUND", "Could not locate anatomical keypoints on the cow."
                    )
                raw_data = c_res[0].keypoints.data[0].cpu().numpy().copy()
                if raw_data.shape[1] >= 3 and int((raw_data[:, 2] >= 0.20).sum()) < 7:
                    raise PipelineError(
                        "LOW_POSE_CONF", "Low keypoint confidence on out-of-domain breed."
                    )
                pts_xy = raw_data[:, :2]
                pts_xy[:, 0] += float(cx1)
                pts_xy[:, 1] += float(cy1)
                return keypoints_array_to_dict(pts_xy)
            best_idx = 0
            if results[0].boxes is not None and len(results[0].boxes.xyxy) > 1:
                boxes = results[0].boxes.xyxy.cpu().numpy()
                ious = [_box_iou(bbox_xyxy, tuple(float(v) for v in bx)) for bx in boxes]
                best_idx = int(np.argmax(ious))
            raw_full = results[0].keypoints.data[best_idx].cpu().numpy()
            if raw_full.shape[1] >= 3 and int((raw_full[:, 2] >= 0.20).sum()) < 7:
                raise PipelineError(
                    "LOW_POSE_CONF",
                    "Low keypoint confidence on out-of-domain breed.",
                )
            pts_xy = raw_full[:, :2]
            return keypoints_array_to_dict(pts_xy)
        finally:
            with self._lock:
                self._active_calls = max(0, self._active_calls - 1)


def _build_yolo_pose_predictor(
    weights_path: Path, *, preload: bool = True
) -> _ManagedYoloPosePredictor:
    return _ManagedYoloPosePredictor(weights_path, preload=preload)


class _ManagedDepthProPredictor:
    """Lazy-loadable & offloadable Apple Depth Pro monocular depth predictor."""

    def __init__(self, *, warmup_async: bool = False) -> None:
        self._lock = threading.RLock()
        self._active_calls = 0
        self._processor: object | None = None
        self._model: object | None = None
        self._device: str = "cpu"
        if warmup_async:
            threading.Thread(target=self.ensure_loaded, daemon=True).start()

    def ensure_loaded(self) -> tuple[object, object, str]:
        import torch
        from transformers import DepthProForDepthEstimation, DepthProImageProcessorFast

        with self._lock:
            if self._model is None or self._processor is None:
                device = "cuda" if torch.cuda.is_available() else "cpu"
                dtype = torch.float16 if device == "cuda" else torch.float32
                proc = DepthProImageProcessorFast.from_pretrained("apple/DepthPro-hf")
                mdl = (
                    DepthProForDepthEstimation.from_pretrained(
                        "apple/DepthPro-hf", torch_dtype=dtype
                    )
                    .to(device)
                    .eval()
                )
                self._processor = proc
                self._model = mdl
                self._device = device
            return self._processor, self._model, self._device

    def loaded_names(self) -> list[str]:
        with self._lock:
            return ["depth_pro"] if self._model is not None else []

    def unload(self, *, force: bool = False) -> bool:
        with self._lock:
            if self._active_calls > 0 and not force:
                return False
            had = self._model is not None or self._processor is not None
            self._model = None
            self._processor = None
        if had:
            release_torch_memory()
        return had

    def __call__(
        self,
        image_bgr: np.ndarray,
        cow_mask: np.ndarray,
        *,
        cancel_event: threading.Event | None = None,
    ) -> tuple[np.ndarray, float]:
        import torch
        from PIL import Image

        _check_cancel(cancel_event)
        with self._lock:
            self._active_calls += 1
        hooks: list[object] = []
        try:
            processor, model, device = self.ensure_loaded()
            _check_cancel(cancel_event)
            masked_bgr = image_bgr.copy()
            masked_bgr[cow_mask == 0] = 0
            mask_work = cow_mask
            h0, w0 = masked_bgr.shape[:2]
            if w0 > 1024:
                s_rz = 1024.0 / w0
                new_wh = (1024, max(1, int(round(h0 * s_rz))))
                masked_bgr = cv2.resize(masked_bgr, new_wh, interpolation=cv2.INTER_AREA)
                mask_work = cv2.resize(cow_mask, new_wh, interpolation=cv2.INTER_NEAREST)
            pil_rgb = Image.fromarray(cv2.cvtColor(masked_bgr, cv2.COLOR_BGR2RGB))
            inputs = processor(images=pil_rgb, return_tensors="pt").to(device)  # type: ignore[operator]
            with self._lock, torch.inference_mode():
                if cancel_event is not None:

                    def _abort_if_cancelled(_mod: object, _inp: object) -> None:
                        if cancel_event.is_set():
                            raise PredictionCancelledError()

                    for submod in model.modules():  # type: ignore[attr-defined]
                        hooks.append(submod.register_forward_pre_hook(_abort_if_cancelled))
                try:
                    outputs = model(**inputs)  # type: ignore[operator]
                finally:
                    for h in hooks:
                        with suppress(Exception):
                            h.remove()  # type: ignore[attr-defined]
                    hooks.clear()
            _check_cancel(cancel_event)
            post = processor.post_process_depth_estimation(  # type: ignore[attr-defined]
                outputs, target_sizes=[(pil_rgb.height, pil_rgb.width)]
            )[0]
            depth_np = post["predicted_depth"].detach().cpu().numpy().astype(np.float32)
            if depth_np.shape[:2] != cow_mask.shape[:2]:
                depth_np = cv2.resize(
                    depth_np,
                    (cow_mask.shape[1], cow_mask.shape[0]),
                    interpolation=cv2.INTER_LINEAR,
                )
                focal = float(post["focal_length"]) * (
                    cow_mask.shape[1] / float(mask_work.shape[1])
                )
            else:
                focal = float(post["focal_length"])
            return depth_np, focal
        finally:
            with self._lock:
                self._active_calls = max(0, self._active_calls - 1)


def _build_depth_pro_predictor(warmup_async: bool = False) -> _ManagedDepthProPredictor:
    return _ManagedDepthProPredictor(warmup_async=warmup_async)


class CattleWeightPipeline:
    """End-to-end DIP + YOLOv8-seg + YOLOv8-pose + Depth Pro + LASSO cattle weight pipeline."""

    def __init__(
        self,
        *,
        seg_predictor: SegPredictor,
        pose_predictor: PosePredictor,
        bundle: RegressionBundle,
        depth_predictor: DepthPredictor | None = None,
        memory_mode: MemoryMode = "on_demand",
        idle_offload_sec: float = 45.0,
    ) -> None:
        self.seg_predictor = seg_predictor
        self.pose_predictor = pose_predictor
        self.bundle = bundle
        self.depth_predictor = depth_predictor
        self.memory_mode: MemoryMode = memory_mode
        self.idle_offload_sec = idle_offload_sec
        self._mode_lock = threading.Lock()
        self._idle_timer: threading.Timer | None = None

    @classmethod
    def from_model_dir(
        cls,
        models_dir: Path,
        *,
        memory_mode: MemoryMode = "on_demand",
        warmup_depth_async: bool | None = None,
    ) -> CattleWeightPipeline:
        """Initialize trained models according to memory_mode ('on_demand' or 'keep_loaded')."""
        bundle = load_bundle(models_dir / "regression_bundle.joblib")
        keep = memory_mode == "keep_loaded"
        do_warmup_depth = keep if warmup_depth_async is None else warmup_depth_async
        seg_predictor = _build_yolo_seg_predictor(models_dir / "seg_best.pt", preload=keep)
        pose_predictor = _build_yolo_pose_predictor(models_dir / "pose_best.pt", preload=keep)
        depth_predictor = (
            _build_depth_pro_predictor(warmup_async=do_warmup_depth)
            if _bundle_needs_3d(bundle)
            else None
        )
        return cls(
            seg_predictor=seg_predictor,
            pose_predictor=pose_predictor,
            bundle=bundle,
            depth_predictor=depth_predictor,
            memory_mode=memory_mode,
        )

    def _predictor_map(self) -> dict[str, object | None]:
        return {
            "seg": self.seg_predictor,
            "pose": self.pose_predictor,
            "depth": self.depth_predictor,
        }

    def _cancel_idle_timer(self) -> None:
        with self._mode_lock:
            if self._idle_timer is not None:
                self._idle_timer.cancel()
                self._idle_timer = None

    def _schedule_idle_offload(self) -> None:
        if self.memory_mode != "on_demand" or self.idle_offload_sec <= 0:
            return
        with self._mode_lock:
            if self._idle_timer is not None:
                self._idle_timer.cancel()
            timer = threading.Timer(self.idle_offload_sec, self._on_idle_timeout)
            timer.daemon = True
            self._idle_timer = timer
            timer.start()

    def _on_idle_timeout(self) -> None:
        if self.memory_mode == "on_demand":
            self.unload_all(force=False)

    def _maybe_unload(self, stage: str, *, hold_models: bool = False) -> None:
        if self.memory_mode != "on_demand":
            return
        if hold_models:
            self._schedule_idle_offload()
            return
        pred = self._predictor_map().get(stage)
        unload_fn = getattr(pred, "unload", None)
        if callable(unload_fn):
            unload_fn()

    def loaded_model_names(self) -> list[str]:
        names: list[str] = []
        for pred in self._predictor_map().values():
            fn = getattr(pred, "loaded_names", None)
            if callable(fn):
                names.extend(fn())
        return names

    def unload_all(self, *, force: bool = False) -> dict[str, Any]:
        self._cancel_idle_timer()
        for pred in self._predictor_map().values():
            fn = getattr(pred, "unload", None)
            if callable(fn):
                fn(force=force)
        release_torch_memory()
        return self.memory_status()

    def set_memory_mode(self, mode: MemoryMode, *, preload: bool = False) -> dict[str, Any]:
        self._cancel_idle_timer()
        with self._mode_lock:
            self.memory_mode = mode
            if mode == "on_demand":
                for pred in self._predictor_map().values():
                    fn = getattr(pred, "unload", None)
                    if callable(fn):
                        fn(force=False)
                release_torch_memory()
            elif preload:
                for pred in self._predictor_map().values():
                    ensure_fn = getattr(pred, "ensure_loaded", None)
                    if callable(ensure_fn):
                        threading.Thread(target=ensure_fn, daemon=True).start()
            return self.memory_status()

    def memory_status(self) -> dict[str, Any]:
        return {
            "mode": "real_models",
            "memory_mode": self.memory_mode,
            "loaded_models": self.loaded_model_names(),
            "process_ram_mb": get_process_ram_mb(),
        }

    def _segment_single_cow(
        self, image_bgr: np.ndarray
    ) -> tuple[np.ndarray, tuple[float, float, float, float], int]:
        t1 = time.perf_counter()
        instances = self.seg_predictor(image_bgr)
        t_seg = int(round((time.perf_counter() - t1) * 1000))
        if not instances:
            raise PipelineError(
                "COW_NOT_FOUND",
                "No cow detected. Take a side view with the whole animal in frame.",
            )
        ranked = sorted(instances, key=lambda item: int(np.count_nonzero(item[0])), reverse=True)
        main_mask, main_bbox = ranked[0]
        main_area = int(np.count_nonzero(main_mask))
        if main_area == 0:
            raise PipelineError(
                "COW_NOT_FOUND",
                "No cow detected. Take a side view with the whole animal in frame.",
            )
        if len(ranked) > 1 and int(np.count_nonzero(ranked[1][0])) >= 0.35 * main_area:
            raise PipelineError("MULTIPLE_COWS", "Photograph one animal at a time.")
        return main_mask, main_bbox, t_seg

    def detect_sticker_preview(
        self,
        image_bgr: np.ndarray,
        sticker_diameter_cm: float,
        *,
        cancel_event: threading.Event | None = None,
        hold_models: bool = False,
    ) -> StickerPreviewOutput:
        """Step 1 ('Calculating dimensions...'): segment cow & highlight sticker for approval."""
        self._cancel_idle_timer()
        _check_cancel(cancel_event)
        try:
            main_mask, _bbox, t_seg = self._segment_single_cow(image_bgr)
        finally:
            self._maybe_unload(
                "seg",
                hold_models=hold_models and not (cancel_event and cancel_event.is_set()),
            )
        _check_cancel(cancel_event)
        t0 = time.perf_counter()
        sticker = detect_sticker(
            image_bgr,
            region_mask=main_mask,
            user_sticker_cm=sticker_diameter_cm,
            training_sticker_cm=self.bundle.training_sticker_cm,
        )
        t_sticker = int(round((time.perf_counter() - t0) * 1000))
        _check_cancel(cancel_event)
        if not sticker.found or sticker.center_xy is None:
            raise PipelineError(
                "STICKER_NOT_FOUND",
                "Sticker not visible. Retake the photo with the sticker facing the camera.",
            )
        preview_b64 = _render_overlay_png_base64(
            image_bgr=image_bgr,
            cow_mask=main_mask,
            sticker_center=sticker.center_xy,
            sticker_radius_px=sticker.radius_px,
            keypoints={},
        )
        return StickerPreviewOutput(
            sticker_obj=sticker,
            sticker={
                "found": True,
                "center_x": round(sticker.center_xy[0], 2),
                "center_y": round(sticker.center_xy[1], 2),
                "radius_px": round(sticker.radius_px, 2),
                "diameter_px": round(sticker.radius_px * 2.0, 2),
                "scale_factor": round(sticker.scale_factor, 2),
            },
            preview_png_base64=preview_b64,
            timing_ms={"segmentation": t_seg, "sticker": t_sticker},
        )

    def predict_image(
        self,
        image_bgr: np.ndarray,
        sticker_diameter_cm: float,
        *,
        verified_sticker: StickerDetection | None = None,
        cancel_event: threading.Event | None = None,
        hold_models: bool = False,
    ) -> PredictionOutput:
        """Run full single-image weight estimation and return API-ready PredictionOutput."""
        self._cancel_idle_timer()
        _check_cancel(cancel_event)
        try:
            main_mask, main_bbox, t_seg = self._segment_single_cow(image_bgr)
        finally:
            self._maybe_unload(
                "seg",
                hold_models=hold_models and not (cancel_event and cancel_event.is_set()),
            )
        _check_cancel(cancel_event)

        # Reuse user-approved sticker if provided; otherwise run DIP sticker detector inside mask.
        t0 = time.perf_counter()
        sticker = (
            verified_sticker
            if verified_sticker is not None
            else detect_sticker(
                image_bgr,
                region_mask=main_mask,
                user_sticker_cm=sticker_diameter_cm,
                training_sticker_cm=self.bundle.training_sticker_cm,
            )
        )
        t_sticker = int(round((time.perf_counter() - t0) * 1000))
        _check_cancel(cancel_event)
        if not sticker.found:
            raise PipelineError(
                "STICKER_NOT_FOUND",
                "Sticker not visible. Retake the photo with the sticker facing the camera.",
            )

        t2 = time.perf_counter()
        try:
            keypoints = self.pose_predictor(image_bgr, main_bbox)
        except PredictionCancelledError:
            raise
        except PipelineError:
            # Cow silhouette & sticker are already verified; fall back to geometric contour points.
            keypoints = estimate_silhouette_keypoints(main_mask)
        finally:
            self._maybe_unload(
                "pose",
                hold_models=hold_models and not (cancel_event and cancel_event.is_set()),
            )
        _check_cancel(cancel_event)
        t_pose = int(round((time.perf_counter() - t2) * 1000))

        t_depth = 0
        feats_3d: dict[str, float] = {}
        if self.depth_predictor is not None and _bundle_needs_3d(self.bundle):
            td0 = time.perf_counter()
            try:
                if isinstance(self.depth_predictor, _ManagedDepthProPredictor):
                    depth_map, focal = self.depth_predictor(
                        image_bgr, main_mask, cancel_event=cancel_event
                    )
                else:
                    depth_map, focal = self.depth_predictor(image_bgr, main_mask)
            finally:
                self._maybe_unload(
                    "depth",
                    hold_models=hold_models and not (cancel_event and cancel_event.is_set()),
                )
            _check_cancel(cancel_event)
            cleaned_cloud = process_depth_to_cleaned_cloud(depth_map, main_mask, focal)
            if cleaned_cloud.shape[0] < 8:
                ys, xs = np.where(main_mask > 0)
                zeros = np.zeros_like(xs, dtype=np.float32)
                cleaned_cloud = np.column_stack(
                    [xs.astype(np.float32), ys.astype(np.float32), zeros]
                )[:500]
            feats_3d = extract_3d_pointcloud_features(cleaned_cloud)
            t_depth = int(round((time.perf_counter() - td0) * 1000))

        t3 = time.perf_counter()
        mask_feats = extract_2d_mask_features(main_mask, scale_factor=sticker.scale_factor)
        pose_feats = extract_pose_features(keypoints, scale_factor=sticker.scale_factor)
        combined = {**mask_feats, **pose_feats, **feats_3d}
        t_features = int(round((time.perf_counter() - t3) * 1000))

        t4 = time.perf_counter()
        raw_weight = self.bundle.predict_row(combined)
        weight_kg = max(10.0, round(float(raw_weight), 1))
        t_reg = int(round((time.perf_counter() - t4) * 1000))

        measurements_cm = bm_pixels_to_cm(
            pose_feats,
            training_sticker_cm=self.bundle.training_sticker_cm,
        )
        overlay_b64 = _render_overlay_png_base64(
            image_bgr=image_bgr,
            cow_mask=main_mask,
            sticker_center=sticker.center_xy,
            sticker_radius_px=sticker.radius_px,
            keypoints=keypoints,
        )

        return PredictionOutput(
            weight_kg=weight_kg,
            sticker={
                "found": True,
                "radius_px": round(sticker.radius_px, 2),
                "scale_factor": round(sticker.scale_factor, 2),
            },
            measurements_cm=measurements_cm,
            overlay_png_base64=overlay_b64,
            timing_ms={
                "sticker": t_sticker,
                "segmentation": t_seg,
                "pose": t_pose,
                "depth": t_depth,
                "features": t_features,
                "regression": t_reg,
            },
            model_version=self.bundle.model_version,
        )
