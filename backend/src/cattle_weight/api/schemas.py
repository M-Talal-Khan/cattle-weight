"""Pydantic request and response schemas for /api/v1."""

from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class HealthResponse(BaseModel):
    """Response for GET /api/v1/health."""

    status: str
    version: str
    database: str


class StickerInfo(BaseModel):
    """Detected reference sticker metadata."""

    found: bool
    radius_px: float
    scale_factor: float


class MeasurementsCm(BaseModel):
    """Estimated anatomical body measurements in cm."""

    heart_girth: float
    body_length: float
    withers_height: float
    hip_height: float


class TimingMs(BaseModel):
    """Per-stage pipeline latency in milliseconds."""

    sticker: int
    segmentation: int
    pose: int
    depth: int
    features: int
    regression: int


class PredictResponse(BaseModel):
    """Response for POST /api/v1/predict."""

    measurement_id: int | None = None
    animal_id: int | None = None
    weight_kg: float
    sticker: StickerInfo
    measurements_cm: MeasurementsCm
    overlay_png_base64: str
    timing_ms: TimingMs
    model_version: str


class AnimalCreate(BaseModel):
    """Payload to register a new animal."""

    tag: str = Field(min_length=1, max_length=64)
    breed: str | None = Field(default=None, max_length=120)


class MeasurementRead(BaseModel):
    """Serialized measurement history entry."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    animal_id: int | None
    image_path: str
    predicted_kg: float
    actual_kg: float | None
    sticker_cm: float
    model_version: str
    created_at: datetime


class AnimalRead(BaseModel):
    """Serialized animal summary."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    tag: str
    breed: str | None
    created_at: datetime


class AnimalDetailRead(AnimalRead):
    """Animal summary with its recorded measurements."""

    measurements: list[MeasurementRead] = []
