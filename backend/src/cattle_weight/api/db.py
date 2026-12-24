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
    """Idempotently add newer herd-management columns on existing SQLite or Postgres DBs."""
    inspector = inspect(target_engine)
    is_sqlite = target_engine.dialect.name == "sqlite"
    bool_false_default = "0" if is_sqlite else "FALSE"

    table_upgrades: dict[str, list[tuple[str, str]]] = {
        "animals": [
            ("user_id", "INTEGER REFERENCES users(id)"),
            ("category", "VARCHAR(64)"),
            ("status", "VARCHAR(32) NOT NULL DEFAULT 'active'"),
            ("target_weight_kg", "FLOAT"),
            ("notes", "VARCHAR(1000)"),
        ],
        "measurements": [
            ("user_id", "INTEGER REFERENCES users(id)"),
            ("notes", "VARCHAR(1000)"),
            ("is_manual", f"BOOLEAN NOT NULL DEFAULT {bool_false_default}"),
        ],
    }

    for table, specs in table_upgrades.items():
        if not inspector.has_table(table):
            continue
        cols = {col["name"] for col in inspector.get_columns(table)}
        missing = [(col_name, ddl) for col_name, ddl in specs if col_name not in cols]
        if not missing:
            continue
        with target_engine.begin() as conn:
            for col_name, ddl in missing:
                conn.execute(text(f"ALTER TABLE {table} ADD COLUMN {col_name} {ddl}"))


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
