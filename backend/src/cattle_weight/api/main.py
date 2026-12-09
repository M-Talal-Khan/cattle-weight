"""FastAPI application entrypoint."""

from __future__ import annotations

from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from cattle_weight.api.config import get_settings
from cattle_weight.api.db import init_db
from cattle_weight.api.routes import router as v1_router
from cattle_weight.pipeline.predict import CattleWeightPipeline, has_trained_models


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator[None, None]:
    """Initialize database tables, upload directory, and trained models with clean teardown."""
    settings = get_settings()
    settings.upload_dir.mkdir(parents=True, exist_ok=True)
    init_db()
    app.state.memory_mode = settings.model_memory_mode
    if has_trained_models(settings.models_dir):
        app.state.pipeline = CattleWeightPipeline.from_model_dir(
            settings.models_dir,
            memory_mode=settings.model_memory_mode,
        )
    else:
        app.state.pipeline = None
    try:
        yield
    finally:
        pipeline = getattr(app.state, "pipeline", None)
        unload_fn = getattr(pipeline, "unload_all", None)
        if callable(unload_fn):
            unload_fn(force=True)
        app.state.pipeline = None


def create_app() -> FastAPI:
    """Build and configure the FastAPI application."""
    settings = get_settings()
    app = FastAPI(
        title=settings.app_name,
        version=settings.app_version,
        lifespan=lifespan,
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.include_router(v1_router)
    return app


app = create_app()
