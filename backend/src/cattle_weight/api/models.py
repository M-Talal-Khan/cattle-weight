"""SQLModel database models for animals and weight measurements."""

from datetime import UTC, datetime

from sqlmodel import Field, Relationship, SQLModel


def _utc_now() -> datetime:
    return datetime.now(UTC)


class Animal(SQLModel, table=True):
    """Registered animal record."""

    __tablename__ = "animals"

    id: int | None = Field(default=None, primary_key=True)
    tag: str = Field(index=True, unique=True, max_length=64)
    breed: str | None = Field(default=None, max_length=120)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    measurements: list["Measurement"] = Relationship(back_populates="animal")


class Measurement(SQLModel, table=True):
    """Single image-based cattle weight prediction record."""

    __tablename__ = "measurements"

    id: int | None = Field(default=None, primary_key=True)
    animal_id: int | None = Field(default=None, foreign_key="animals.id", index=True)
    image_path: str = Field(max_length=512)
    predicted_kg: float
    actual_kg: float | None = Field(default=None)
    sticker_cm: float
    model_version: str = Field(max_length=64)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    animal: Animal | None = Relationship(back_populates="measurements")
