"""SQLModel database models for users, animals, and weight measurements."""

from datetime import UTC, datetime

from sqlalchemy import UniqueConstraint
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
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    owner: User | None = Relationship(back_populates="animals")
    measurements: list["Measurement"] = Relationship(back_populates="animal")


class Measurement(SQLModel, table=True):
    """Single image-based cattle weight prediction record."""

    __tablename__ = "measurements"

    id: int | None = Field(default=None, primary_key=True)
    user_id: int | None = Field(default=None, foreign_key="users.id", index=True)
    animal_id: int | None = Field(default=None, foreign_key="animals.id", index=True)
    image_path: str = Field(max_length=512)
    predicted_kg: float
    actual_kg: float | None = Field(default=None)
    sticker_cm: float
    model_version: str = Field(max_length=64)
    created_at: datetime = Field(default_factory=_utc_now, nullable=False)

    owner: User | None = Relationship(back_populates="measurements")
    animal: Animal | None = Relationship(back_populates="measurements")
