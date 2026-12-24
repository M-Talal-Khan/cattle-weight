"""Pydantic request and response schemas for /api/v1."""

from __future__ import annotations

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class HealthResponse(BaseModel):
    """Response for GET /api/v1/health."""

    status: str
    version: str
    database: str
    mode: str = "stub"


class MemoryModeUpdate(BaseModel):
    """Payload for PUT /api/v1/system/memory."""

    memory_mode: Literal["on_demand", "keep_loaded"]
    preload: bool = False


class MemoryStatusResponse(BaseModel):
    """Current model RAM residency and lifecycle mode."""

    mode: str
    memory_mode: Literal["on_demand", "keep_loaded"]
    loaded_models: list[str]
    process_ram_mb: float


class RegisterRequest(BaseModel):
    """Payload to register a new user account."""

    email: str = Field(min_length=3, max_length=255)
    full_name: str = Field(min_length=1, max_length=120)
    password: str = Field(min_length=6, max_length=72)


class LoginRequest(BaseModel):
    """Payload to sign in with email and password."""

    email: str = Field(min_length=3, max_length=255)
    password: str = Field(min_length=1, max_length=72)


class UserRead(BaseModel):
    """Serialized public user profile."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    email: str
    full_name: str
    created_at: datetime


class AuthResponse(BaseModel):
    """JWT token and user profile returned on register or login."""

    access_token: str
    token_type: str = "bearer"
    user: UserRead


class StickerInfo(BaseModel):
    """Detected reference sticker metadata."""

    found: bool
    radius_px: float
    scale_factor: float


class StickerPreviewInfo(BaseModel):
    """Detailed Step-1 sticker coordinates for approval & pass-through to Step 2."""

    found: bool
    center_x: float
    center_y: float
    radius_px: float
    diameter_px: float
    scale_factor: float


class StickerPreviewResponse(BaseModel):
    """Response for POST /api/v1/predict/sticker-preview ('Calculating dimensions...')."""

    sticker: StickerPreviewInfo
    preview_png_base64: str
    zoom_png_base64: str
    timing_ms: dict[str, int]
    mode: str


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


JobStatusLiteral = Literal["running", "completed", "failed", "cancelled"]


class AsyncPredictStartResponse(BaseModel):
    """Response for POST /api/v1/predict/async (202 Accepted)."""

    job_id: str
    request_id: str
    status: JobStatusLiteral = "running"


class AsyncPredictJobStatusResponse(BaseModel):
    """Response for GET /api/v1/predict/jobs/{job_id}."""

    job_id: str
    status: JobStatusLiteral
    result: PredictResponse | None = None
    error_code: str | None = None
    error_message: str | None = None


AnimalStatus = Literal["active", "ready_for_sale", "sold", "archived"]


class MeasurementUpdate(BaseModel):
    """Payload for PATCH /api/v1/measurements/{id} (real weight, date, animal link, or note)."""

    actual_kg: float | None = Field(default=None, gt=0.0, le=2500.0)
    weight_kg: float | None = Field(default=None, gt=0.0, le=2500.0)
    recorded_at: datetime | None = None
    animal_id: int | None = None
    notes: str | None = Field(default=None, max_length=1000)


class ManualMeasurementCreate(BaseModel):
    """Payload to log a real physical/calculated weight without an image."""

    weight_kg: float = Field(gt=0.0, le=2500.0)
    animal_id: int | None = None
    notes: str | None = Field(default=None, max_length=1000)
    recorded_at: datetime | None = None


class AnimalCreate(BaseModel):
    """Payload to register a new animal."""

    tag: str = Field(min_length=1, max_length=64)
    breed: str | None = Field(default=None, max_length=120)
    category: str | None = Field(default=None, max_length=64)
    status: AnimalStatus = "active"
    target_weight_kg: float | None = Field(default=None, gt=0.0, le=2500.0)
    notes: str | None = Field(default=None, max_length=1000)


class AnimalUpdate(BaseModel):
    """Payload for PATCH /api/v1/animals/{id} to update herd management fields."""

    tag: str | None = Field(default=None, min_length=1, max_length=64)
    breed: str | None = Field(default=None, max_length=120)
    category: str | None = Field(default=None, max_length=64)
    status: AnimalStatus | None = None
    target_weight_kg: float | None = Field(default=None, gt=0.0, le=2500.0)
    notes: str | None = Field(default=None, max_length=1000)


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
    notes: str | None = None
    is_manual: bool = False
    created_at: datetime


class AnimalRead(BaseModel):
    """Serialized animal summary with weight-tracking & growth roll-ups."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    tag: str
    breed: str | None = None
    category: str | None = None
    status: AnimalStatus = "active"
    target_weight_kg: float | None = None
    notes: str | None = None
    created_at: datetime
    latest_weight_kg: float | None = None
    starting_weight_kg: float | None = None
    previous_weight_kg: float | None = None
    total_gain_kg: float | None = None
    recent_change_kg: float | None = None
    avg_daily_gain_kg: float | None = None
    avg_gain_per_checkup_kg: float | None = None
    days_since_weighed: int | None = None
    estimated_days_to_target: int | None = None
    measurement_count: int = 0
    latest_measured_at: datetime | None = None


class SampleImageRead(BaseModel):
    """Built-in or Kaggle sample cow image available for 1-click testing."""

    filename: str
    label: str
    suggested_sticker_cm: float = 4.4
    actual_kg: float | None = None


class AnimalDetailRead(AnimalRead):
    """Animal summary with its recorded measurements."""

    measurements: list[MeasurementRead] = []
