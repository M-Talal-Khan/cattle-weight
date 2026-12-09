"""Application configuration loaded from environment variables."""

from __future__ import annotations

from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime settings for the Cattle Weight API."""

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    app_name: str = "Cattle Weight API"
    app_version: str = "0.2.0"
    database_url: str = "postgresql+psycopg://cattle:cattle_dev_password@db:5432/cattle_weight"
    upload_dir: Path = Path("/app/uploads")
    models_dir: Path = Path("/app/models")
    samples_dir: Path = Path("sample_images")
    max_upload_mb: int = 10
    default_training_sticker_cm: float = 4.4
    model_version: str = "stub_v0"
    model_memory_mode: Literal["on_demand", "keep_loaded"] = "on_demand"
    jwt_secret_key: str = "dev-only-cattle-weight-jwt-secret-key-2026"
    jwt_expire_minutes: int = 10080  # 7 days


@lru_cache
def get_settings() -> Settings:
    """Return cached settings instance."""
    return Settings()
