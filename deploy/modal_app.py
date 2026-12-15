"""Modal serverless GPU deployment for the KiloMoo FastAPI backend."""

from __future__ import annotations

from pathlib import Path

import modal

REPO_ROOT = Path(__file__).resolve().parent.parent

app = modal.App("kilomoo-api")

uploads_vol = modal.Volume.from_name("kilomoo-uploads", create_if_missing=True)
hf_cache_vol = modal.Volume.from_name("kilomoo-hf-cache", create_if_missing=True)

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
    .add_local_dir(REPO_ROOT / "models", remote_path="/app/models", copy=True)
    .add_local_dir(
        REPO_ROOT / "sample_images",
        remote_path="/app/sample_images",
        copy=True,
    )
    .env(
        {
            "MODELS_DIR": "/app/models",
            "UPLOAD_DIR": "/app/uploads",
            "SAMPLES_DIR": "/app/sample_images",
            "HF_HOME": "/app/hf_cache",
            "MODEL_MEMORY_MODE": "on_demand",
        }
    )
)


@app.function(
    image=image,
    cpu=8.0,
    memory=16384,
    scaledown_window=120,
    timeout=300,
    volumes={
        "/app/uploads": uploads_vol,
        "/app/hf_cache": hf_cache_vol,
    },
    secrets=[modal.Secret.from_name("kilomoo-secrets")],
)
@modal.concurrent(max_inputs=8)
@modal.asgi_app()
def fastapi_app():
    """Serve the FastAPI application on Modal with T4 GPU."""
    from cattle_weight.api.main import create_app

    return create_app()
