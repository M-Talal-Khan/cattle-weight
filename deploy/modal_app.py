"""Modal serverless GPU deployment for the KiloMoo FastAPI backend.

Supports both:
  1. Hosted multi-user mode (default): Neon PostgreSQL DATABASE_URL via `kilomoo-secrets`
  2. Bring Your Own Free Modal Server mode: SQLite stored on persistent `kilomoo-uploads`
     volume (`DATABASE_URL=sqlite:////app/uploads/kilomoo.db`), requiring only 1 Modal account.

Deploy via:
  - Windows:  scripts/deploy_modal.ps1
  - Linux/Mac: scripts/deploy_modal.sh
  - Direct:   modal deploy deploy/modal_app.py
"""

from __future__ import annotations

import os
from pathlib import Path

import modal

REPO_ROOT = Path(__file__).resolve().parent.parent

APP_NAME = os.environ.get("KILOMOO_MODAL_APP_NAME", "kilomoo-api").strip() or "kilomoo-api"
SECRET_NAME = (
    os.environ.get("KILOMOO_MODAL_SECRET_NAME", "kilomoo-secrets").strip() or "kilomoo-secrets"
)
UPLOADS_VOL_NAME = (
    os.environ.get("KILOMOO_UPLOADS_VOLUME", "kilomoo-uploads").strip() or "kilomoo-uploads"
)
HF_CACHE_VOL_NAME = (
    os.environ.get("KILOMOO_HF_CACHE_VOLUME", "kilomoo-hf-cache").strip() or "kilomoo-hf-cache"
)
GPU_TYPE = os.environ.get("KILOMOO_MODAL_GPU", "T4").strip() or "T4"
USE_SQLITE_SINGLE_CONTAINER = os.environ.get("KILOMOO_DB_MODE", "").strip().lower() == "sqlite"

MODELS_DIR_LOCAL = REPO_ROOT / "models"
SAMPLES_DIR_LOCAL = REPO_ROOT / "sample_images"

app = modal.App(APP_NAME)

uploads_vol = modal.Volume.from_name(UPLOADS_VOL_NAME, create_if_missing=True)
hf_cache_vol = modal.Volume.from_name(HF_CACHE_VOL_NAME, create_if_missing=True)

image = (
    modal.Image.debian_slim(python_version="3.11")
    .pip_install_from_requirements(str(REPO_ROOT / "backend" / "requirements.txt"))
    .pip_install("torch", "torchvision")
    .run_commands("pip install --no-deps ultralytics")
    .pip_install(
        "pyyaml",
        "requests",
        "matplotlib",
        "tqdm",
        "psutil",
        "py-cpuinfo",
        "ultralytics-thop",
        "transformers>=4.48.0",
        "accelerate",
    )
    .add_local_dir(REPO_ROOT / "backend" / "src", remote_path="/app/src", copy=True)
    .add_local_file(
        REPO_ROOT / "backend" / "pyproject.toml",
        remote_path="/app/pyproject.toml",
        copy=True,
    )
    .run_commands("pip install --no-deps -e /app")
)

if MODELS_DIR_LOCAL.is_dir() and any(MODELS_DIR_LOCAL.glob("*.pt")):
    image = image.add_local_dir(MODELS_DIR_LOCAL, remote_path="/app/models", copy=True)
else:
    # Ensure directory exists so FastAPI can still boot cleanly in stub mode until weights are added
    image = image.run_commands("mkdir -p /app/models")

if SAMPLES_DIR_LOCAL.is_dir():
    image = image.add_local_dir(SAMPLES_DIR_LOCAL, remote_path="/app/sample_images", copy=True)
else:
    image = image.run_commands("mkdir -p /app/sample_images")

image = image.env(
    {
        "MODELS_DIR": "/app/models",
        "UPLOAD_DIR": "/app/uploads",
        "SAMPLES_DIR": "/app/sample_images",
        "HF_HOME": "/app/hf_cache",
        "MODEL_MEMORY_MODE": "on_demand",
    }
)


_FUNCTION_KWARGS: dict[str, object] = {
    "image": image,
    "gpu": GPU_TYPE,
    "memory": 8192,
    "scaledown_window": 120,
    "timeout": 300,
    "volumes": {
        "/app/uploads": uploads_vol,
        "/app/hf_cache": hf_cache_vol,
    },
    "secrets": [modal.Secret.from_name(SECRET_NAME)],
}
if USE_SQLITE_SINGLE_CONTAINER:
    # Prevent concurrent container write conflicts when using SQLite on a Modal Volume.
    _FUNCTION_KWARGS["max_containers"] = 1


@app.function(**_FUNCTION_KWARGS)
@modal.concurrent(max_inputs=8)
@modal.asgi_app()
def fastapi_app():
    """Serve the FastAPI application on Modal with serverless GPU."""
    from fastapi import Request

    from cattle_weight.api.main import create_app

    api = create_app()

    if os.environ.get("DATABASE_URL", "").startswith("sqlite"):

        @api.middleware("http")
        async def _commit_sqlite_volume_on_write(request: Request, call_next):
            response = await call_next(request)
            if request.method in {"POST", "PATCH", "PUT", "DELETE"} or (
                "/predict/jobs/" in request.url.path
            ):
                try:
                    await uploads_vol.commit.aio()
                except Exception:
                    pass
            return response

    return api
