FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PORT=7860 \
    HOME=/home/user \
    HF_HOME=/app/hf_cache \
    MODELS_DIR=/app/models \
    UPLOAD_DIR=/app/uploads \
    SAMPLES_DIR=/app/sample_images \
    MODEL_MEMORY_MODE=on_demand

RUN useradd -m -u 1000 user

WORKDIR /app

COPY backend/requirements.txt backend/pyproject.toml ./
RUN pip install --upgrade pip && \
    pip install -r requirements.txt && \
    pip install torch torchvision --index-url https://download.pytorch.org/whl/cpu && \
    pip install --no-deps ultralytics && \
    pip install pyyaml requests matplotlib tqdm psutil py-cpuinfo ultralytics-thop "transformers>=4.48.0" accelerate

COPY backend/src ./src
RUN pip install --no-deps -e .

COPY models ./models
COPY sample_images ./sample_images

RUN mkdir -p /app/uploads /app/models /app/hf_cache && \
    chown -R user:user /app

USER user

EXPOSE 7860

CMD ["sh", "-c", "uvicorn cattle_weight.api.main:app --host 0.0.0.0 --port ${PORT:-7860}"]
