"""Versioned API routes under /api/v1 (Auth, Sticker Preview, Predict, Animals, Measurements)."""

from __future__ import annotations

import asyncio
import base64
import contextlib
import math
import re
import threading
from datetime import UTC, datetime
from io import BytesIO
from pathlib import Path
from typing import Annotated
from uuid import uuid4

import cv2
import numpy as np
from fastapi import (
    APIRouter,
    BackgroundTasks,
    Depends,
    File,
    Form,
    HTTPException,
    Request,
    Response,
    UploadFile,
    status,
)
from fastapi.responses import FileResponse
from PIL import Image, ImageOps, UnidentifiedImageError
from sqlmodel import Session, select

from cattle_weight.api.auth import (
    create_access_token,
    get_current_user,
    hash_password,
    verify_password,
)
from cattle_weight.api.config import Settings, get_settings
from cattle_weight.api.db import check_db_connection, get_session
from cattle_weight.api.models import Animal, Measurement, PredictionJob, User
from cattle_weight.api.schemas import (
    AnimalCreate,
    AnimalDetailRead,
    AnimalRead,
    AnimalUpdate,
    AsyncPredictJobStatusResponse,
    AsyncPredictStartResponse,
    AuthResponse,
    HealthResponse,
    LoginRequest,
    ManualMeasurementCreate,
    MeasurementRead,
    MeasurementsCm,
    MeasurementUpdate,
    MemoryModeUpdate,
    MemoryStatusResponse,
    PredictResponse,
    RegisterRequest,
    SampleImageRead,
    StickerInfo,
    StickerPreviewInfo,
    StickerPreviewResponse,
    TimingMs,
    UserRead,
)
from cattle_weight.pipeline.predict import (
    PipelineError,
    PredictionCancelledError,
    get_process_ram_mb,
    predict_stub,
    release_torch_memory,
)
from cattle_weight.pipeline.sticker import (
    StickerDetection,
    compute_target_radius_px,
    detect_sticker,
)

router = APIRouter(prefix="/api/v1", tags=["v1"])

_ALLOWED_FORMATS = {"JPEG": "jpg", "PNG": "png", "WEBP": "webp"}
_MAX_INFER_WIDTH = 1280


def _validate_and_load_image(raw_bytes: bytes, max_mb: int) -> tuple[Image.Image, str]:
    """Verify upload size and image readability, returning EXIF-transposed RGB image and ext."""
    if len(raw_bytes) > max_mb * 1024 * 1024:
        raise HTTPException(
            status_code=status.HTTP_413_CONTENT_TOO_LARGE,
            detail={"code": "FILE_TOO_LARGE", "message": f"Image exceeds {max_mb} MB limit."},
        )
    try:
        with Image.open(BytesIO(raw_bytes)) as img:
            fmt = (img.format or "").upper()
            if fmt not in _ALLOWED_FORMATS:
                raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail={
                        "code": "INVALID_IMAGE",
                        "message": "Unsupported image. Use a JPEG or PNG photo.",
                    },
                )
            transposed = ImageOps.exif_transpose(img).convert("RGB")
            return transposed, _ALLOWED_FORMATS[fmt]
    except UnidentifiedImageError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail={
                "code": "INVALID_IMAGE",
                "message": "Unsupported image. Use a JPEG or PNG photo.",
            },
        ) from exc


def _to_resized_bgr(pil_rgb: Image.Image) -> np.ndarray:
    """Convert PIL RGB to BGR and deterministically cap width at 1280 px."""
    bgr = cv2.cvtColor(np.asarray(pil_rgb), cv2.COLOR_RGB2BGR)
    h, w = bgr.shape[:2]
    if w > _MAX_INFER_WIDTH:
        new_h = max(1, int(round(h * (_MAX_INFER_WIDTH / float(w)))))
        bgr = cv2.resize(bgr, (_MAX_INFER_WIDTH, new_h), interpolation=cv2.INTER_AREA)
    return bgr


def _encode_png_base64(canvas_bgr: np.ndarray, max_w: int = 800) -> str:
    h, w = canvas_bgr.shape[:2]
    work = canvas_bgr
    if w > max_w:
        scale = max_w / float(w)
        work = cv2.resize(
            work, (max_w, max(1, int(round(h * scale)))), interpolation=cv2.INTER_AREA
        )
    ok, buf = cv2.imencode(".png", work)
    if not ok:
        return ""
    return base64.b64encode(buf.tobytes()).decode("ascii")


def _encode_zoom_crop(image_bgr: np.ndarray, cx: float, cy: float, radius_px: float) -> str:
    """Render a zoomed-in square crop around the detected sticker with a crisp green ring."""
    h, w = image_bgr.shape[:2]
    icx, icy = int(round(cx)), int(round(cy))
    pad = max(40, int(round(radius_px * 3.0)))
    y1, y2 = max(0, icy - pad), min(h, icy + pad)
    x1, x2 = max(0, icx - pad), min(w, icx + pad)
    crop = image_bgr[y1:y2, x1:x2].copy()
    if crop.size == 0:
        crop = image_bgr.copy()
        x1, y1 = 0, 0
    cv2.circle(
        crop,
        (icx - x1, icy - y1),
        max(2, int(round(radius_px))),
        (0, 255, 0),
        2,
    )
    cv2.circle(crop, (icx - x1, icy - y1), 3, (0, 255, 0), -1)
    return _encode_png_base64(crop, max_w=280)


def _save_upload(upload_dir: Path, raw_bytes: bytes, ext: str) -> str:
    """Persist uploaded image bytes to the configured volume and return its filename."""
    upload_dir.mkdir(parents=True, exist_ok=True)
    filename = f"{uuid4().hex}.{ext}"
    (upload_dir / filename).write_bytes(raw_bytes)
    return filename


def _as_utc(dt: datetime) -> datetime:
    """Normalize naive UTC datetimes (e.g. from SQLite) to timezone-aware UTC."""
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


def _clean_optional_str(val: str | None) -> str | None:
    if val is None:
        return None
    stripped = val.strip()
    return stripped if stripped else None


def _effective_kg(m: Measurement) -> float:
    """Authoritative animal weight: real physical weight if logged, else AI estimate."""
    return m.actual_kg if m.actual_kg is not None else m.predicted_kg


def _enrich_animal_read(animal: Animal) -> AnimalRead:
    sorted_m = sorted(
        animal.measurements,
        key=lambda m: (_as_utc(m.created_at), m.id or 0),
        reverse=True,
    )
    latest = sorted_m[0] if sorted_m else None
    oldest = sorted_m[-1] if sorted_m else None
    previous = sorted_m[1] if len(sorted_m) >= 2 else None

    latest_val = _effective_kg(latest) if latest is not None else None
    oldest_val = _effective_kg(oldest) if oldest is not None else None
    prev_val = _effective_kg(previous) if previous is not None else None

    latest_kg = round(latest_val, 2) if latest_val is not None else None
    starting_kg = round(oldest_val, 2) if oldest_val is not None else None
    previous_kg = round(prev_val, 2) if prev_val is not None else None
    total_gain_kg = (
        round(latest_val - oldest_val, 2)
        if (latest_val is not None and oldest_val is not None and len(sorted_m) >= 2)
        else None
    )
    recent_change_kg = (
        round(latest_val - prev_val, 2)
        if (latest_val is not None and prev_val is not None)
        else None
    )
    avg_per_checkup_kg = (
        round((latest_val - oldest_val) / (len(sorted_m) - 1), 2)
        if (latest_val is not None and oldest_val is not None and len(sorted_m) >= 2)
        else None
    )

    adg_kg: float | None = None
    if (
        latest is not None
        and oldest is not None
        and latest_val is not None
        and oldest_val is not None
        and len(sorted_m) >= 2
    ):
        elapsed_days = (
            _as_utc(latest.created_at) - _as_utc(oldest.created_at)
        ).total_seconds() / 86400.0
        # Require ~1 day span so back-to-back test photos never produce fake daily spikes
        if elapsed_days >= 0.9:
            adg_kg = round((latest_val - oldest_val) / elapsed_days, 3)

    days_since: int | None = None
    if latest is not None:
        delta_sec = (datetime.now(UTC) - _as_utc(latest.created_at)).total_seconds()
        days_since = max(0, int(delta_sec // 86400))

    est_days_to_target: int | None = None
    if animal.target_weight_kg is not None and latest_val is not None:
        if latest_val >= animal.target_weight_kg:
            est_days_to_target = 0
        elif adg_kg is not None and adg_kg >= 0.05:
            est_days_to_target = int(
                math.ceil((animal.target_weight_kg - latest_val) / adg_kg)
            )

    raw_status = animal.status if animal.status in {
        "active",
        "ready_for_sale",
        "sold",
        "archived",
    } else "active"

    return AnimalRead(
        id=animal.id or 0,
        tag=animal.tag,
        breed=animal.breed,
        category=animal.category,
        status=raw_status,  # type: ignore[arg-type]
        target_weight_kg=animal.target_weight_kg,
        notes=animal.notes,
        created_at=animal.created_at,
        latest_weight_kg=latest_kg,
        starting_weight_kg=starting_kg,
        previous_weight_kg=previous_kg,
        total_gain_kg=total_gain_kg,
        recent_change_kg=recent_change_kg,
        avg_daily_gain_kg=adg_kg,
        avg_gain_per_checkup_kg=avg_per_checkup_kg,
        days_since_weighed=days_since,
        estimated_days_to_target=est_days_to_target,
        measurement_count=len(sorted_m),
        latest_measured_at=latest.created_at if latest is not None else None,
    )


# ---------------------------------------------------------------------------
# Health
# ---------------------------------------------------------------------------


@router.get("/health", response_model=HealthResponse)
def health(
    request: Request,
    response: Response,
    settings: Annotated[Settings, Depends(get_settings)],
) -> HealthResponse:
    """Return service status, version, database connectivity, and inference mode."""
    db_ok = check_db_connection()
    if not db_ok:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    pipeline = getattr(request.app.state, "pipeline", None)
    return HealthResponse(
        status="ok" if db_ok else "degraded",
        version=settings.app_version,
        database="connected" if db_ok else "disconnected",
        mode="real_models" if pipeline is not None else "stub",
    )


def _current_memory_status(request: Request, settings: Settings) -> MemoryStatusResponse:
    pipeline = getattr(request.app.state, "pipeline", None)
    if pipeline is not None:
        return MemoryStatusResponse(**pipeline.memory_status())
    mode_val = getattr(request.app.state, "memory_mode", settings.model_memory_mode)
    return MemoryStatusResponse(
        mode="stub",
        memory_mode=mode_val,
        loaded_models=[],
        process_ram_mb=get_process_ram_mb(),
    )


@router.get("/system/memory", response_model=MemoryStatusResponse)
def get_memory_status(
    request: Request,
    settings: Annotated[Settings, Depends(get_settings)],
) -> MemoryStatusResponse:
    """Return active model RAM residency, loaded model names, and lifecycle mode."""
    return _current_memory_status(request, settings)


@router.put("/system/memory", response_model=MemoryStatusResponse)
def update_memory_mode(
    payload: MemoryModeUpdate,
    request: Request,
    current_user: Annotated[User, Depends(get_current_user)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> MemoryStatusResponse:
    """Switch between 'on_demand' (auto-offload after inference) and 'keep_loaded'."""
    _ = current_user
    request.app.state.memory_mode = payload.memory_mode
    pipeline = getattr(request.app.state, "pipeline", None)
    if pipeline is not None:
        status_dict = pipeline.set_memory_mode(payload.memory_mode, preload=payload.preload)
        return MemoryStatusResponse(**status_dict)
    return _current_memory_status(request, settings)


@router.post("/system/memory/offload", response_model=MemoryStatusResponse)
def offload_models_now(
    request: Request,
    current_user: Annotated[User, Depends(get_current_user)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> MemoryStatusResponse:
    """Immediately release all loaded AI models from memory and trigger garbage collection."""
    _ = current_user
    pipeline = getattr(request.app.state, "pipeline", None)
    if pipeline is not None:
        return MemoryStatusResponse(**pipeline.unload_all())
    release_torch_memory()
    return _current_memory_status(request, settings)


# ---------------------------------------------------------------------------
# Authentication
# ---------------------------------------------------------------------------


@router.post("/auth/register", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
def register(
    payload: RegisterRequest,
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> AuthResponse:
    """Register a new user account and return an access token."""
    normalized_email = payload.email.strip().lower()
    if "@" not in normalized_email:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail={"code": "INVALID_EMAIL", "message": "Enter a valid email address."},
        )
    existing = session.exec(select(User).where(User.email == normalized_email)).first()
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": "EMAIL_EXISTS",
                "message": "An account with this email already exists.",
            },
        )
    user = User(
        email=normalized_email,
        full_name=payload.full_name.strip(),
        password_hash=hash_password(payload.password),
    )
    session.add(user)
    session.commit()
    session.refresh(user)
    token = create_access_token(user.id or 0, settings)
    return AuthResponse(access_token=token, user=UserRead.model_validate(user))


@router.post("/auth/login", response_model=AuthResponse)
def login(
    payload: LoginRequest,
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> AuthResponse:
    """Authenticate an existing user and return a fresh JWT access token."""
    normalized_email = payload.email.strip().lower()
    user = session.exec(select(User).where(User.email == normalized_email)).first()
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={"code": "INVALID_CREDENTIALS", "message": "Incorrect email or password."},
        )
    token = create_access_token(user.id or 0, settings)
    return AuthResponse(access_token=token, user=UserRead.model_validate(user))


@router.get("/auth/me", response_model=UserRead)
def get_me(current_user: Annotated[User, Depends(get_current_user)]) -> UserRead:
    """Return the profile of the currently authenticated user."""
    return UserRead.model_validate(current_user)


# ---------------------------------------------------------------------------
# Step 1: Sticker Preview ("Calculating dimensions...") & Step 2: Predict
# ---------------------------------------------------------------------------


def _get_cancel_registry(request: Request) -> dict[str, threading.Event]:
    registry = getattr(request.app.state, "cancel_registry", None)
    if registry is None:
        registry = {}
        request.app.state.cancel_registry = registry
    return registry


def _get_cancelled_ids(request: Request) -> set[str]:
    cancelled_ids = getattr(request.app.state, "cancelled_request_ids", None)
    if cancelled_ids is None:
        cancelled_ids = set()
        request.app.state.cancelled_request_ids = cancelled_ids
    return cancelled_ids


async def _run_cancellable_inference(
    request: Request,
    request_id: str | None,
    fn: object,
    **kwargs: object,
) -> object:
    """Run synchronous pipeline work in a worker thread while watching for disconnect or cancel."""
    cancel_event = threading.Event()
    registry = _get_cancel_registry(request)
    cancelled_ids = _get_cancelled_ids(request)
    if request_id:
        if request_id in cancelled_ids:
            cancelled_ids.discard(request_id)
            raise PredictionCancelledError()
        registry[request_id] = cancel_event

    async def _watch_disconnect() -> None:
        while not cancel_event.is_set():
            try:
                if await request.is_disconnected():
                    cancel_event.set()
                    return
            except Exception:
                return
            await asyncio.sleep(0.25)

    watcher = asyncio.create_task(_watch_disconnect())
    try:
        return await asyncio.to_thread(fn, cancel_event=cancel_event, **kwargs)  # type: ignore[arg-type]
    finally:
        cancel_event.set()
        watcher.cancel()
        with contextlib.suppress(asyncio.CancelledError):
            await watcher
        if request_id:
            registry.pop(request_id, None)
            cancelled_ids.discard(request_id)


@router.post("/predict/cancel/{request_id}")
def cancel_prediction(
    request_id: str,
    request: Request,
    current_user: Annotated[User, Depends(get_current_user)],
) -> dict[str, object]:
    """Cooperative abort signal for an active sticker-preview or prediction request."""
    _ = current_user
    registry = _get_cancel_registry(request)
    ev = registry.get(request_id)
    if ev is not None:
        ev.set()
    else:
        cancelled_ids = _get_cancelled_ids(request)
        if len(cancelled_ids) > 256:
            cancelled_ids.clear()
        cancelled_ids.add(request_id)
    return {"cancelled": True, "request_id": request_id}


@router.post("/predict/sticker-preview", response_model=StickerPreviewResponse)
async def sticker_preview(
    request: Request,
    current_user: Annotated[User, Depends(get_current_user)],
    settings: Annotated[Settings, Depends(get_settings)],
    image: UploadFile = File(...),
    sticker_diameter_cm: float = Form(..., ge=2.0, le=30.0),
    request_id: str | None = Form(default=None),
    hold_models: bool = Form(default=False),
) -> StickerPreviewResponse:
    """Step 1 ('Calculating dimensions...'): detect yellow sticker and return approval preview."""
    _ = current_user
    raw_bytes = await image.read()
    pil_rgb, _ = _validate_and_load_image(raw_bytes, settings.max_upload_mb)
    image_bgr = _to_resized_bgr(pil_rgb)

    pipeline = getattr(request.app.state, "pipeline", None)
    if pipeline is not None:
        try:
            prev = await _run_cancellable_inference(
                request,
                request_id,
                pipeline.detect_sticker_preview,
                image_bgr=image_bgr,
                sticker_diameter_cm=sticker_diameter_cm,
                hold_models=hold_models,
            )
        except PredictionCancelledError as exc:
            raise HTTPException(
                status_code=499,
                detail={"code": exc.code, "message": exc.message},
            ) from exc
        except PipelineError as exc:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={"code": exc.code, "message": exc.message},
            ) from exc
        st = prev.sticker_obj
        cx, cy = st.center_xy if st.center_xy is not None else (0.0, 0.0)
        zoom_b64 = _encode_zoom_crop(image_bgr, cx, cy, st.radius_px)
        return StickerPreviewResponse(
            sticker=StickerPreviewInfo(**prev.sticker),
            preview_png_base64=prev.preview_png_base64,
            zoom_png_base64=zoom_b64,
            timing_ms=prev.timing_ms,
            mode="real_models",
        )

    # Stub mode: still attempt real classical DIP sticker detection on the uploaded photo first!
    dip_st = detect_sticker(
        image_bgr,
        user_sticker_cm=sticker_diameter_cm,
        training_sticker_cm=settings.default_training_sticker_cm,
    )
    h, w = image_bgr.shape[:2]
    if dip_st.found and dip_st.center_xy is not None:
        cx, cy = dip_st.center_xy
        r_px = dip_st.radius_px
        scale_f = dip_st.scale_factor
    else:
        cx, cy = w * 0.52, h * 0.48
        r_px = max(8.0, min(w, h) * 0.08)
        target_r = compute_target_radius_px(
            sticker_diameter_cm, settings.default_training_sticker_cm
        )
        scale_f = target_r / r_px

    canvas = image_bgr.copy()
    cv2.circle(canvas, (int(round(cx)), int(round(cy))), max(2, int(round(r_px))), (0, 255, 0), 3)
    preview_b64 = _encode_png_base64(canvas)
    zoom_b64 = _encode_zoom_crop(image_bgr, cx, cy, r_px)
    return StickerPreviewResponse(
        sticker=StickerPreviewInfo(
            found=True,
            center_x=round(cx, 2),
            center_y=round(cy, 2),
            radius_px=round(r_px, 2),
            diameter_px=round(r_px * 2.0, 2),
            scale_factor=round(scale_f, 2),
        ),
        preview_png_base64=preview_b64,
        zoom_png_base64=zoom_b64,
        timing_ms={"segmentation": 1, "sticker": 5},
        mode="stub",
    )


def _get_active_async_jobs(app: object) -> set[str]:
    state = getattr(app, "state", app)
    active = getattr(state, "active_async_jobs", None)
    if active is None:
        active = set()
        state.active_async_jobs = active
    return active


def _build_verified_sticker(
    pipeline: object,
    settings: Settings,
    sticker_diameter_cm: float,
    verified_center_x: float | None,
    verified_center_y: float | None,
    verified_radius_px: float | None,
) -> StickerDetection | None:
    if (
        verified_center_x is None
        or verified_center_y is None
        or verified_radius_px is None
    ):
        return None
    train_cm = (
        pipeline.bundle.training_sticker_cm  # type: ignore[attr-defined]
        if pipeline is not None
        else settings.default_training_sticker_cm
    )
    target_r = compute_target_radius_px(sticker_diameter_cm, train_cm)
    return StickerDetection(
        found=True,
        center_xy=(verified_center_x, verified_center_y),
        radius_px=verified_radius_px,
        area_px=math.pi * (verified_radius_px**2),
        circularity=1.0,
        scale_factor=target_r / verified_radius_px,
        method="verified",
    )


def _persist_prediction_record(
    *,
    session: Session,
    user_id: int | None,
    animal_id: int | None,
    stored_filename: str,
    sticker_diameter_cm: float,
    actual_kg: float | None,
    prediction: object,
    overlay_b64: str,
) -> PredictResponse:
    record = Measurement(
        user_id=user_id,
        animal_id=animal_id,
        image_path=stored_filename,
        predicted_kg=prediction.weight_kg,  # type: ignore[attr-defined]
        actual_kg=actual_kg,
        sticker_cm=sticker_diameter_cm,
        model_version=prediction.model_version,  # type: ignore[attr-defined]
    )
    session.add(record)
    session.commit()
    session.refresh(record)
    return PredictResponse(
        measurement_id=record.id,
        animal_id=record.animal_id,
        weight_kg=prediction.weight_kg,  # type: ignore[attr-defined]
        sticker=StickerInfo(**prediction.sticker),  # type: ignore[attr-defined]
        measurements_cm=MeasurementsCm(**prediction.measurements_cm),  # type: ignore[attr-defined]
        overlay_png_base64=overlay_b64,
        timing_ms=TimingMs(**prediction.timing_ms),  # type: ignore[attr-defined]
        model_version=prediction.model_version,  # type: ignore[attr-defined]
    )


def _run_stub_prediction_overlay(
    *,
    image_bgr: np.ndarray,
    sticker_diameter_cm: float,
    model_version: str,
    verified_center_x: float | None,
    verified_center_y: float | None,
    verified_radius_px: float | None,
) -> tuple[object, str]:
    prediction = predict_stub(
        sticker_diameter_cm=sticker_diameter_cm,
        model_version=model_version,
    )
    canvas = image_bgr.copy()
    h, w = canvas.shape[:2]
    cx = verified_center_x if verified_center_x is not None else w * 0.52
    cy = verified_center_y if verified_center_y is not None else h * 0.48
    r_px = (
        verified_radius_px
        if verified_radius_px is not None
        else max(8.0, min(w, h) * 0.08)
    )
    cv2.rectangle(
        canvas,
        (int(w * 0.14), int(h * 0.18)),
        (int(w * 0.86), int(h * 0.84)),
        (255, 160, 40),
        2,
    )
    cv2.circle(
        canvas,
        (int(round(cx)), int(round(cy))),
        max(2, int(round(r_px))),
        (0, 255, 0),
        3,
    )
    overlay_b64 = _encode_png_base64(canvas) or prediction.overlay_png_base64
    return prediction, overlay_b64


def _execute_async_job_sync(
    *,
    app: object,
    bind_engine: object,
    settings: Settings,
    job_id: str,
    request_id: str,
    user_id: int | None,
    animal_id: int | None,
    stored_filename: str,
    image_bgr: np.ndarray,
    sticker_diameter_cm: float,
    actual_kg: float | None,
    verified_center_x: float | None,
    verified_center_y: float | None,
    verified_radius_px: float | None,
    hold_models: bool,
) -> None:
    """Worker thread for POST /api/v1/predict/async; immune to client HTTP disconnects."""
    active_jobs = _get_active_async_jobs(app)
    app_state = getattr(app, "state", app)
    registry: dict[str, threading.Event] | None = getattr(
        app_state, "cancel_registry", None
    )
    if registry is None:
        registry = {}
        app_state.cancel_registry = registry
    cancelled_ids: set[str] | None = getattr(
        app_state, "cancelled_request_ids", None
    )
    if cancelled_ids is None:
        cancelled_ids = set()
        app_state.cancelled_request_ids = cancelled_ids

    cancel_event = threading.Event()
    if request_id in cancelled_ids:
        cancelled_ids.discard(request_id)
        cancel_event.set()
    registry[request_id] = cancel_event

    pipeline = getattr(app_state, "pipeline", None)
    verified_st = _build_verified_sticker(
        pipeline,
        settings,
        sticker_diameter_cm,
        verified_center_x,
        verified_center_y,
        verified_radius_px,
    )

    try:
        if cancel_event.is_set():
            raise PredictionCancelledError()

        if pipeline is not None:
            prediction = pipeline.predict_image(
                image_bgr=image_bgr,
                sticker_diameter_cm=sticker_diameter_cm,
                verified_sticker=verified_st,
                hold_models=hold_models,
                cancel_event=cancel_event,
            )
            overlay_b64 = prediction.overlay_png_base64
        else:
            prediction, overlay_b64 = _run_stub_prediction_overlay(
                image_bgr=image_bgr,
                sticker_diameter_cm=sticker_diameter_cm,
                model_version=settings.model_version,
                verified_center_x=verified_center_x,
                verified_center_y=verified_center_y,
                verified_radius_px=verified_radius_px,
            )

        with Session(bind_engine) as bg_session:  # type: ignore[arg-type]
            resp_obj = _persist_prediction_record(
                session=bg_session,
                user_id=user_id,
                animal_id=animal_id,
                stored_filename=stored_filename,
                sticker_diameter_cm=sticker_diameter_cm,
                actual_kg=actual_kg,
                prediction=prediction,
                overlay_b64=overlay_b64,
            )
            job = bg_session.get(PredictionJob, job_id)
            if job is not None:
                job.status = "completed"
                job.measurement_id = resp_obj.measurement_id
                job.result_json = resp_obj.model_dump_json()
                job.updated_at = datetime.now(UTC)
                bg_session.add(job)
                bg_session.commit()
    except PredictionCancelledError as exc:
        (settings.upload_dir / stored_filename).unlink(missing_ok=True)
        with Session(bind_engine) as bg_session:  # type: ignore[arg-type]
            job = bg_session.get(PredictionJob, job_id)
            if job is not None:
                job.status = "cancelled"
                job.error_code = exc.code
                job.error_message = exc.message
                job.updated_at = datetime.now(UTC)
                bg_session.add(job)
                bg_session.commit()
    except PipelineError as exc:
        (settings.upload_dir / stored_filename).unlink(missing_ok=True)
        with Session(bind_engine) as bg_session:  # type: ignore[arg-type]
            job = bg_session.get(PredictionJob, job_id)
            if job is not None:
                job.status = "failed"
                job.error_code = exc.code
                job.error_message = exc.message
                job.updated_at = datetime.now(UTC)
                bg_session.add(job)
                bg_session.commit()
    except Exception as exc:
        (settings.upload_dir / stored_filename).unlink(missing_ok=True)
        with Session(bind_engine) as bg_session:  # type: ignore[arg-type]
            job = bg_session.get(PredictionJob, job_id)
            if job is not None:
                job.status = "failed"
                job.error_code = "INTERNAL_ERROR"
                job.error_message = str(exc)[:950]
                job.updated_at = datetime.now(UTC)
                bg_session.add(job)
                bg_session.commit()
    finally:
        active_jobs.discard(job_id)
        registry.pop(request_id, None)
        cancelled_ids.discard(request_id)


@router.post(
    "/predict/async",
    response_model=AsyncPredictStartResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
async def predict_async(
    request: Request,
    background_tasks: BackgroundTasks,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
    image: UploadFile = File(...),
    sticker_diameter_cm: float = Form(..., ge=2.0, le=30.0),
    animal_id: int | None = Form(default=None),
    actual_kg: float | None = Form(default=None, gt=0.0),
    verified_center_x: float | None = Form(default=None),
    verified_center_y: float | None = Form(default=None),
    verified_radius_px: float | None = Form(default=None, gt=0.0),
    request_id: str | None = Form(default=None),
    hold_models: bool = Form(default=False),
) -> AsyncPredictStartResponse:
    """Enqueue an async cattle weight prediction immune to mobile socket suspension."""
    if animal_id is not None:
        animal = session.get(Animal, animal_id)
        if animal is None or animal.user_id != current_user.id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Animal not found.",
            )

    raw_bytes = await image.read()
    pil_rgb, ext = _validate_and_load_image(raw_bytes, settings.max_upload_mb)
    stored_filename = _save_upload(settings.upload_dir, raw_bytes, ext)
    image_bgr = _to_resized_bgr(pil_rgb)

    job_id = uuid4().hex
    eff_request_id = request_id or f"job_{job_id}"
    job = PredictionJob(
        id=job_id,
        user_id=current_user.id,
        animal_id=animal_id,
        request_id=eff_request_id,
        status="running",
    )
    session.add(job)
    session.commit()

    active_jobs = _get_active_async_jobs(request.app)
    active_jobs.add(job_id)
    bind_engine = session.get_bind()

    background_tasks.add_task(
        _execute_async_job_sync,
        app=request.app,
        bind_engine=bind_engine,
        settings=settings,
        job_id=job_id,
        request_id=eff_request_id,
        user_id=current_user.id,
        animal_id=animal_id,
        stored_filename=stored_filename,
        image_bgr=image_bgr,
        sticker_diameter_cm=sticker_diameter_cm,
        actual_kg=actual_kg,
        verified_center_x=verified_center_x,
        verified_center_y=verified_center_y,
        verified_radius_px=verified_radius_px,
        hold_models=hold_models,
    )

    return AsyncPredictStartResponse(
        job_id=job_id,
        request_id=eff_request_id,
        status="running",
    )


@router.get("/predict/jobs/{job_id}", response_model=AsyncPredictJobStatusResponse)
def get_prediction_job_status(
    job_id: str,
    request: Request,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> AsyncPredictJobStatusResponse:
    """Poll status and retrieve completed result of an async prediction job."""
    job = session.get(PredictionJob, job_id)
    if job is None or job.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Prediction job not found.",
        )

    if job.status == "running":
        active_jobs = _get_active_async_jobs(request.app)
        age_sec = (datetime.now(UTC) - _as_utc(job.updated_at)).total_seconds()
        if job.id not in active_jobs and age_sec > 330:
            job.status = "failed"
            job.error_code = "JOB_EXPIRED"
            job.error_message = "Server restarted before job completed. Tap Try Again."
            job.updated_at = datetime.now(UTC)
            session.add(job)
            session.commit()

    parsed_result: PredictResponse | None = None
    if job.status == "completed" and job.result_json:
        parsed_result = PredictResponse.model_validate_json(job.result_json)

    raw_status = (
        job.status
        if job.status in {"running", "completed", "failed", "cancelled"}
        else "failed"
    )
    return AsyncPredictJobStatusResponse(
        job_id=job.id,
        status=raw_status,  # type: ignore[arg-type]
        result=parsed_result,
        error_code=job.error_code,
        error_message=job.error_message,
    )


@router.post("/predict", response_model=PredictResponse)
async def predict(
    request: Request,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
    image: UploadFile = File(...),
    sticker_diameter_cm: float = Form(..., ge=2.0, le=30.0),
    animal_id: int | None = Form(default=None),
    actual_kg: float | None = Form(default=None, gt=0.0),
    verified_center_x: float | None = Form(default=None),
    verified_center_y: float | None = Form(default=None),
    verified_radius_px: float | None = Form(default=None, gt=0.0),
    request_id: str | None = Form(default=None),
    hold_models: bool = Form(default=False),
) -> PredictResponse:
    """Estimate cattle weight from a side-view photo (reuses verified sticker if provided)."""
    if animal_id is not None:
        animal = session.get(Animal, animal_id)
        if animal is None or animal.user_id != current_user.id:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")

    raw_bytes = await image.read()
    pil_rgb, ext = _validate_and_load_image(raw_bytes, settings.max_upload_mb)
    stored_filename = _save_upload(settings.upload_dir, raw_bytes, ext)
    image_bgr = _to_resized_bgr(pil_rgb)

    pipeline = getattr(request.app.state, "pipeline", None)
    verified_st = _build_verified_sticker(
        pipeline,
        settings,
        sticker_diameter_cm,
        verified_center_x,
        verified_center_y,
        verified_radius_px,
    )

    if pipeline is not None:
        try:
            prediction = await _run_cancellable_inference(
                request,
                request_id,
                pipeline.predict_image,
                image_bgr=image_bgr,
                sticker_diameter_cm=sticker_diameter_cm,
                verified_sticker=verified_st,
                hold_models=hold_models,
            )
        except PredictionCancelledError as exc:
            (settings.upload_dir / stored_filename).unlink(missing_ok=True)
            raise HTTPException(
                status_code=499,
                detail={"code": exc.code, "message": exc.message},
            ) from exc
        except PipelineError as exc:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={"code": exc.code, "message": exc.message},
            ) from exc
        overlay_b64 = prediction.overlay_png_base64  # type: ignore[attr-defined]
    else:
        prediction, overlay_b64 = _run_stub_prediction_overlay(
            image_bgr=image_bgr,
            sticker_diameter_cm=sticker_diameter_cm,
            model_version=settings.model_version,
            verified_center_x=verified_center_x,
            verified_center_y=verified_center_y,
            verified_radius_px=verified_radius_px,
        )

    return _persist_prediction_record(
        session=session,
        user_id=current_user.id,
        animal_id=animal_id,
        stored_filename=stored_filename,
        sticker_diameter_cm=sticker_diameter_cm,
        actual_kg=actual_kg,
        prediction=prediction,
        overlay_b64=overlay_b64,
    )


# ---------------------------------------------------------------------------
# Measurements & Animals (User-Scoped)
# ---------------------------------------------------------------------------


@router.get("/measurements", response_model=list[MeasurementRead])
def list_measurements(
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
    limit: int = 50,
) -> list[Measurement]:
    """List recent measurements recorded by the current user, newest first."""
    stmt = (
        select(Measurement)
        .where(Measurement.user_id == current_user.id)
        .order_by(Measurement.created_at.desc())
        .limit(min(200, max(1, limit)))
    )
    return list(session.exec(stmt).all())


@router.post(
    "/measurements/manual",
    response_model=MeasurementRead,
    status_code=status.HTTP_201_CREATED,
)
def create_standalone_manual_measurement(
    payload: ManualMeasurementCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> Measurement:
    """Log a real physical or tape-calculated weight without an image (linked or unlinked)."""
    if payload.animal_id is not None:
        animal = session.get(Animal, payload.animal_id)
        if animal is None or animal.user_id != current_user.id:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")

    rounded_kg = round(payload.weight_kg, 1)
    recorded_ts = (
        _as_utc(payload.recorded_at)
        if payload.recorded_at is not None
        else datetime.now(UTC)
    )
    record = Measurement(
        user_id=current_user.id,
        animal_id=payload.animal_id,
        image_path="manual_entry",
        predicted_kg=rounded_kg,
        actual_kg=rounded_kg,
        sticker_cm=0.0,
        model_version="manual_scale",
        notes=_clean_optional_str(payload.notes),
        is_manual=True,
        created_at=recorded_ts,
    )
    session.add(record)
    session.commit()
    session.refresh(record)
    return record


@router.patch("/measurements/{measurement_id}", response_model=MeasurementRead)
def update_measurement(
    measurement_id: int,
    payload: MeasurementUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> Measurement:
    """Update real weight, manual weight value, date, linked animal ear tag, or notes."""
    record = session.get(Measurement, measurement_id)
    if record is None or record.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Measurement not found.")

    fields = payload.model_fields_set
    if "weight_kg" in fields and payload.weight_kg is not None:
        rounded_w = round(payload.weight_kg, 1)
        if record.is_manual:
            record.predicted_kg = rounded_w
            record.actual_kg = rounded_w
        else:
            record.actual_kg = rounded_w
    elif "actual_kg" in fields:
        if record.is_manual:
            if payload.actual_kg is not None:
                rounded_a = round(payload.actual_kg, 1)
                record.predicted_kg = rounded_a
                record.actual_kg = rounded_a
        else:
            record.actual_kg = (
                round(payload.actual_kg, 1) if payload.actual_kg is not None else None
            )

    if "recorded_at" in fields and payload.recorded_at is not None:
        record.created_at = _as_utc(payload.recorded_at)

    if "animal_id" in fields:
        if payload.animal_id is not None:
            animal = session.get(Animal, payload.animal_id)
            if animal is None or animal.user_id != current_user.id:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Animal not found.",
                )
        record.animal_id = payload.animal_id
    if "notes" in fields:
        record.notes = _clean_optional_str(payload.notes)

    session.add(record)
    session.commit()
    session.refresh(record)
    return record


@router.delete(
    "/measurements/{measurement_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
def delete_measurement(
    measurement_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> Response:
    """Delete a measurement record owned by the current user."""
    record = session.get(Measurement, measurement_id)
    if record is None or record.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Measurement not found.")
    img_name = record.image_path
    session.delete(record)
    session.commit()
    if img_name and img_name != "manual_entry" and Path(img_name).name == img_name:
        (settings.upload_dir / img_name).unlink(missing_ok=True)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/measurements/{measurement_id}/image")
def get_measurement_image(
    measurement_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> FileResponse:
    """Serve the saved upload photo for a user's measurement record."""
    record = session.get(Measurement, measurement_id)
    if record is None or record.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Measurement not found.")
    if not record.image_path or record.image_path == "manual_entry":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="No photo on record.")
    if Path(record.image_path).name != record.image_path:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid image path.")
    target = (settings.upload_dir / record.image_path).resolve()
    if not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Photo file not found.")
    return FileResponse(target)


@router.post("/animals", response_model=AnimalRead, status_code=status.HTTP_201_CREATED)
def create_animal(
    payload: AnimalCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> AnimalRead:
    """Register a new animal under the current user's herd."""
    clean_tag = payload.tag.strip()
    if not clean_tag:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail={"code": "INVALID_TAG", "message": "Ear tag cannot be empty."},
        )
    existing = session.exec(
        select(Animal).where(Animal.user_id == current_user.id, Animal.tag == clean_tag)
    ).first()
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": "DUPLICATE_TAG",
                "message": f"Animal with tag '{clean_tag}' already exists in your herd.",
            },
        )
    animal = Animal(
        user_id=current_user.id,
        tag=clean_tag,
        breed=_clean_optional_str(payload.breed),
        category=_clean_optional_str(payload.category),
        status=payload.status,
        target_weight_kg=(
            round(payload.target_weight_kg, 1)
            if payload.target_weight_kg is not None
            else None
        ),
        notes=_clean_optional_str(payload.notes),
    )
    session.add(animal)
    session.commit()
    session.refresh(animal)
    return _enrich_animal_read(animal)


@router.patch("/animals/{animal_id}", response_model=AnimalRead)
def update_animal(
    animal_id: int,
    payload: AnimalUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> AnimalRead:
    """Update an animal's tag, breed, category, status, target weight, or notes."""
    animal = session.get(Animal, animal_id)
    if animal is None or animal.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")

    fields = payload.model_fields_set
    if "tag" in fields and payload.tag is not None:
        clean_tag = payload.tag.strip()
        if not clean_tag:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={"code": "INVALID_TAG", "message": "Ear tag cannot be empty."},
            )
        if clean_tag != animal.tag:
            dup = session.exec(
                select(Animal).where(
                    Animal.user_id == current_user.id,
                    Animal.tag == clean_tag,
                    Animal.id != animal.id,
                )
            ).first()
            if dup is not None:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail={
                        "code": "DUPLICATE_TAG",
                        "message": f"Animal with tag '{clean_tag}' already exists in your herd.",
                    },
                )
            animal.tag = clean_tag

    if "breed" in fields:
        animal.breed = _clean_optional_str(payload.breed)
    if "category" in fields:
        animal.category = _clean_optional_str(payload.category)
    if "status" in fields and payload.status is not None:
        animal.status = payload.status
    if "target_weight_kg" in fields:
        animal.target_weight_kg = (
            round(payload.target_weight_kg, 1)
            if payload.target_weight_kg is not None
            else None
        )
    if "notes" in fields:
        animal.notes = _clean_optional_str(payload.notes)

    session.add(animal)
    session.commit()
    session.refresh(animal)
    return _enrich_animal_read(animal)


@router.delete(
    "/animals/{animal_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
def delete_animal(
    animal_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
    delete_measurements: bool = False,
) -> Response:
    """Delete an animal profile (detaches or deletes its measurement history)."""
    animal = session.get(Animal, animal_id)
    if animal is None or animal.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")

    linked_records = list(animal.measurements)
    files_to_remove: list[str] = []
    for rec in linked_records:
        if delete_measurements:
            if rec.image_path and rec.image_path != "manual_entry":
                files_to_remove.append(rec.image_path)
            session.delete(rec)
        else:
            rec.animal_id = None
            session.add(rec)

    session.flush()
    session.delete(animal)
    session.commit()

    for img_name in files_to_remove:
        if Path(img_name).name == img_name:
            (settings.upload_dir / img_name).unlink(missing_ok=True)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/animals/{animal_id}/measurements",
    response_model=MeasurementRead,
    status_code=status.HTTP_201_CREATED,
)
def create_manual_measurement(
    animal_id: int,
    payload: ManualMeasurementCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> Measurement:
    """Log a manual physical-scale or purchase weight directly onto an animal's timeline."""
    animal = session.get(Animal, animal_id)
    if animal is None or animal.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")

    rounded_kg = round(payload.weight_kg, 1)
    recorded_ts = (
        _as_utc(payload.recorded_at)
        if payload.recorded_at is not None
        else datetime.now(UTC)
    )
    record = Measurement(
        user_id=current_user.id,
        animal_id=animal.id,
        image_path="manual_entry",
        predicted_kg=rounded_kg,
        actual_kg=rounded_kg,
        sticker_cm=0.0,
        model_version="manual_scale",
        notes=_clean_optional_str(payload.notes),
        is_manual=True,
        created_at=recorded_ts,
    )
    session.add(record)
    session.commit()
    session.refresh(record)
    return record


@router.get("/animals", response_model=list[AnimalRead])
def list_animals(
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> list[AnimalRead]:
    """List all animals belonging to the current user, newest first."""
    stmt = (
        select(Animal).where(Animal.user_id == current_user.id).order_by(Animal.created_at.desc())
    )
    animals = list(session.exec(stmt).all())
    return [_enrich_animal_read(a) for a in animals]


@router.get("/animals/{animal_id}", response_model=AnimalDetailRead)
def get_animal(
    animal_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    session: Annotated[Session, Depends(get_session)],
) -> AnimalDetailRead:
    """Fetch one animal owned by the current user along with its measurement history."""
    animal = session.get(Animal, animal_id)
    if animal is None or animal.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")
    sorted_m = sorted(
        animal.measurements,
        key=lambda m: (_as_utc(m.created_at), m.id or 0),
        reverse=True,
    )
    summary = _enrich_animal_read(animal)
    return AnimalDetailRead(
        **summary.model_dump(),
        measurements=[MeasurementRead.model_validate(m) for m in sorted_m],
    )


# ---------------------------------------------------------------------------
# Sample Test Cattle Images (1-Click Demo Strip)
# ---------------------------------------------------------------------------

_DATASET_NAME_RE = re.compile(r"^(?P<id>\d+)(?:_b4-\d+)?_s_(?P<kg>\d+(?:\.\d+)?)_[A-Za-z]$")


def _describe_sample(path: Path) -> SampleImageRead:
    m = _DATASET_NAME_RE.match(path.stem)
    if m:
        kg = float(m.group("kg"))
        return SampleImageRead(
            filename=path.name,
            label=f"Dataset Cow #{m.group('id')} ({kg:.0f} kg actual)",
            suggested_sticker_cm=4.4,
            actual_kg=kg,
        )
    is_10cm = "10cm" in path.stem.lower()
    clean = path.stem.replace("_", " ").title()
    return SampleImageRead(
        filename=path.name,
        label=f"{clean} ({'10 cm Crosshair' if is_10cm else '4.4 cm Marker'})",
        suggested_sticker_cm=10.0 if is_10cm else 4.4,
        actual_kg=None,
    )


@router.get("/samples", response_model=list[SampleImageRead])
def list_sample_images(
    settings: Annotated[Settings, Depends(get_settings)],
) -> list[SampleImageRead]:
    """List sample cattle images available in sample_images/ for 1-click testing."""
    folder = settings.samples_dir
    if not folder.is_dir():
        return []
    exts = {".jpg", ".jpeg", ".png", ".webp"}
    files = sorted(p for p in folder.iterdir() if p.is_file() and p.suffix.lower() in exts)
    return [_describe_sample(p) for p in files]


@router.get("/samples/{filename}")
def get_sample_image(
    filename: str,
    settings: Annotated[Settings, Depends(get_settings)],
) -> FileResponse:
    """Serve raw bytes of a sample test cow photo."""
    if Path(filename).name != filename:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid filename.")
    target = (settings.samples_dir / filename).resolve()
    if not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Sample not found.")
    return FileResponse(target)
