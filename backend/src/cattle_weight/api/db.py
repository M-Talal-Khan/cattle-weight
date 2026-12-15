"""Database engine, session management, and health check helpers."""

from __future__ import annotations

from collections.abc import Generator
from functools import lru_cache

from sqlalchemy import inspect, text
from sqlalchemy.engine import Engine
from sqlmodel import Session, SQLModel, create_engine

from cattle_weight.api.config import get_settings


@lru_cache
def get_engine(database_url: str | None = None) -> Engine:
    """Create and cache the SQLAlchemy engine."""
    url = database_url or get_settings().database_url
    if url.startswith("postgres://"):
        url = "postgresql+psycopg://" + url[len("postgres://") :]
    elif url.startswith("postgresql://"):
        url = "postgresql+psycopg://" + url[len("postgresql://") :]
    connect_args = {"check_same_thread": False, "timeout": 30} if url.startswith("sqlite") else {}
    return create_engine(url, echo=False, pool_pre_ping=True, connect_args=connect_args)


def _upgrade_legacy_columns(target_engine: Engine) -> None:
    """Ensure Phase-1 user_id columns exist when upgrading an older local DB volume."""
    inspector = inspect(target_engine)
    for table in ("animals", "measurements"):
        if not inspector.has_table(table):
            continue
        cols = {col["name"] for col in inspector.get_columns(table)}
        if "user_id" not in cols:
            with target_engine.begin() as conn:
                conn.execute(
                    text(f"ALTER TABLE {table} ADD COLUMN user_id INTEGER REFERENCES users(id)")
                )


def init_db(engine: Engine | None = None) -> None:
    """Create database tables via SQLModel metadata and apply idempotent column upgrades."""
    from cattle_weight.api import models  # noqa: F401  # ensure models are registered

    target = engine or get_engine()
    SQLModel.metadata.create_all(target)
    _upgrade_legacy_columns(target)


def get_session() -> Generator[Session, None, None]:
    """Yield a database session per request."""
    with Session(get_engine()) as session:
        yield session


def check_db_connection(engine: Engine | None = None) -> bool:
    """Return True if the database responds to a simple SELECT 1 query."""
    try:
        with Session(engine or get_engine()) as session:
            session.exec(text("SELECT 1"))
        return True
    except Exception:
        return False
