"""SQLModel database models for users, animals, and weight measurements."""

from datetime import UTC, datetime

from sqlalchemy import Column, Text, UniqueConstraint
from sqlmodel import Field, Relationship, SQLModel


def _utc_now() -> datetime:
    return datetime.now(UTC)


class User(SQLModel, table=True):
    """Registered application user."""

    __tablename__ = "users"

    id: int | None = Field(default=None, primary_key=True)
    email: str = Field(index=True, unique=True, max_length=255)
    full_name: str = Field(max_length=120)
    password_hash: str = Field(max_length=255)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    animals: list["Animal"] = Relationship(back_populates="owner")
    measurements: list["Measurement"] = Relationship(back_populates="owner")


class Animal(SQLModel, table=True):
    """Registered animal record owned by a user."""

    __tablename__ = "animals"
    __table_args__ = (UniqueConstraint("user_id", "tag", name="uq_animals_user_tag"),)

    id: int | None = Field(default=None, primary_key=True)
    user_id: int | None = Field(default=None, foreign_key="users.id", index=True)
    tag: str = Field(index=True, max_length=64)
    breed: str | None = Field(default=None, max_length=120)
    category: str | None = Field(default=None, max_length=64)
    status: str = Field(default="active", max_length=32)
    target_weight_kg: float | None = Field(default=None)
    notes: str | None = Field(default=None, max_length=1000)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    owner: User | None = Relationship(back_populates="animals")
    measurements: list["Measurement"] = Relationship(back_populates="animal")


class Measurement(SQLModel, table=True):
    """Single cattle weight record (AI photo prediction or manual scale checkup)."""

    __tablename__ = "measurements"

    id: int | None = Field(default=None, primary_key=True)
    user_id: int | None = Field(default=None, foreign_key="users.id", index=True)
    animal_id: int | None = Field(default=None, foreign_key="animals.id", index=True)
    image_path: str = Field(max_length=512)
    predicted_kg: float
    actual_kg: float | None = Field(default=None)
    sticker_cm: float
    model_version: str = Field(max_length=64)
    notes: str | None = Field(default=None, max_length=1000)
    is_manual: bool = Field(default=False, nullable=False)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    owner: User | None = Relationship(back_populates="measurements")
    animal: Animal | None = Relationship(back_populates="measurements")


class PredictionJob(SQLModel, table=True):
    """Persistent async weight-prediction job surviving mobile app backgrounding."""

    __tablename__ = "prediction_jobs"

    id: str = Field(primary_key=True, max_length=64)
    user_id: int | None = Field(default=None, foreign_key="users.id", index=True)
    animal_id: int | None = Field(default=None, foreign_key="animals.id")
    request_id: str | None = Field(default=None, max_length=128)
    status: str = Field(default="running", max_length=32, index=True)
    measurement_id: int | None = Field(default=None, foreign_key="measurements.id")
    result_json: str | None = Field(default=None, sa_column=Column(Text, nullable=True))
    error_code: str | None = Field(default=None, max_length=64)
    error_message: str | None = Field(default=None, max_length=1000)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)
    updated_at: datetime = Field(default_factory=_utc_now, nullable=False)
