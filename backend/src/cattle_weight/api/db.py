"""Database engine, session management, and health check helpers."""

from __future__ import annotations

from collections.abc import Generator
from functools import lru_cache

from sqlalchemy import text
from sqlalchemy.engine import Engine
from sqlmodel import Session, SQLModel, create_engine

from cattle_weight.api.config import get_settings


@lru_cache
def get_engine(database_url: str | None = None) -> Engine:
    """Create and cache the SQLAlchemy engine."""
    url = database_url or get_settings().database_url
    connect_args = {"check_same_thread": False} if url.startswith("sqlite") else {}
    return create_engine(url, echo=False, pool_pre_ping=True, connect_args=connect_args)


def init_db(engine: Engine | None = None) -> None:
    """Create database tables via SQLModel metadata (Phase 0 MVP)."""
    from cattle_weight.api import models  # noqa: F401  # ensure models are registered

    SQLModel.metadata.create_all(engine or get_engine())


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
