"""Versioned API routes under /api/v1."""

from __future__ import annotations

from io import BytesIO
from pathlib import Path
from typing import Annotated
from uuid import uuid4

import cv2
import numpy as np
from fastapi import (
    APIRouter,
    Depends,
    File,
    Form,
    HTTPException,
    Request,
    Response,
    UploadFile,
    status,
)
from PIL import Image, ImageOps, UnidentifiedImageError
from sqlmodel import Session, select

from cattle_weight.api.config import Settings, get_settings
from cattle_weight.api.db import check_db_connection, get_session
from cattle_weight.api.models import Animal, Measurement
from cattle_weight.api.schemas import (
    AnimalCreate,
    AnimalDetailRead,
    AnimalRead,
    HealthResponse,
    MeasurementsCm,
    PredictResponse,
    StickerInfo,
    TimingMs,
)
from cattle_weight.pipeline.predict import PipelineError, predict_stub

router = APIRouter(prefix="/api/v1", tags=["v1"])

_ALLOWED_FORMATS = {"JPEG": "jpg", "PNG": "png"}


def _validate_and_load_image(raw_bytes: bytes, max_mb: int) -> tuple[Image.Image, str]:
    """Verify upload size and JPEG/PNG readability, returning transposed image and extension."""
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


def _save_upload(upload_dir: Path, raw_bytes: bytes, ext: str) -> str:
    """Persist uploaded image bytes to the configured volume and return its filename."""
    upload_dir.mkdir(parents=True, exist_ok=True)
    filename = f"{uuid4().hex}.{ext}"
    (upload_dir / filename).write_bytes(raw_bytes)
    return filename


@router.get("/health", response_model=HealthResponse)
def health(
    response: Response,
    settings: Annotated[Settings, Depends(get_settings)],
) -> HealthResponse:
    """Return service status, version, and database connectivity."""
    db_ok = check_db_connection()
    if not db_ok:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    return HealthResponse(
        status="ok" if db_ok else "degraded",
        version=settings.app_version,
        database="connected" if db_ok else "disconnected",
    )


@router.post("/predict", response_model=PredictResponse)
async def predict(
    request: Request,
    session: Annotated[Session, Depends(get_session)],
    settings: Annotated[Settings, Depends(get_settings)],
    image: UploadFile = File(...),
    sticker_diameter_cm: float = Form(..., ge=2.0, le=20.0),
    animal_id: int | None = Form(default=None),
    actual_kg: float | None = Form(default=None, gt=0.0),
) -> PredictResponse:
    """Estimate cattle weight from a side-view photo (uses trained models if mounted, else stub)."""
    if animal_id is not None and session.get(Animal, animal_id) is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")

    raw_bytes = await image.read()
    pil_rgb, ext = _validate_and_load_image(raw_bytes, settings.max_upload_mb)
    stored_filename = _save_upload(settings.upload_dir, raw_bytes, ext)

    pipeline = getattr(request.app.state, "pipeline", None)
    if pipeline is not None:
        image_bgr = cv2.cvtColor(np.asarray(pil_rgb), cv2.COLOR_RGB2BGR)
        try:
            prediction = pipeline.predict_image(
                image_bgr=image_bgr,
                sticker_diameter_cm=sticker_diameter_cm,
            )
        except PipelineError as exc:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={"code": exc.code, "message": exc.message},
            ) from exc
    else:
        prediction = predict_stub(
            sticker_diameter_cm=sticker_diameter_cm,
            model_version=settings.model_version,
        )

    record = Measurement(
        animal_id=animal_id,
        image_path=stored_filename,
        predicted_kg=prediction.weight_kg,
        actual_kg=actual_kg,
        sticker_cm=sticker_diameter_cm,
        model_version=prediction.model_version,
    )
    session.add(record)
    session.commit()
    session.refresh(record)

    return PredictResponse(
        measurement_id=record.id,
        animal_id=record.animal_id,
        weight_kg=prediction.weight_kg,
        sticker=StickerInfo(**prediction.sticker),
        measurements_cm=MeasurementsCm(**prediction.measurements_cm),
        overlay_png_base64=prediction.overlay_png_base64,
        timing_ms=TimingMs(**prediction.timing_ms),
        model_version=prediction.model_version,
    )


@router.post("/animals", response_model=AnimalRead, status_code=status.HTTP_201_CREATED)
def create_animal(
    payload: AnimalCreate,
    session: Annotated[Session, Depends(get_session)],
) -> Animal:
    """Register a new animal by unique tag."""
    existing = session.exec(select(Animal).where(Animal.tag == payload.tag)).first()
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Animal with tag '{payload.tag}' already exists.",
        )
    animal = Animal(tag=payload.tag, breed=payload.breed)
    session.add(animal)
    session.commit()
    session.refresh(animal)
    return animal


@router.get("/animals", response_model=list[AnimalRead])
def list_animals(session: Annotated[Session, Depends(get_session)]) -> list[Animal]:
    """List all registered animals newest first."""
    return list(session.exec(select(Animal).order_by(Animal.created_at.desc())).all())


@router.get("/animals/{animal_id}", response_model=AnimalDetailRead)
def get_animal(
    animal_id: int,
    session: Annotated[Session, Depends(get_session)],
) -> Animal:
    """Fetch one animal along with its measurement history."""
    animal = session.get(Animal, animal_id)
    if animal is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Animal not found.")
    _ = animal.measurements  # load relationship before response serialization
    return animal
