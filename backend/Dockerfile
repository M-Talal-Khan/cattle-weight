FROM python:3.11-slim

ARG INSTALL_ML=false

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

COPY requirements.txt pyproject.toml ./
RUN pip install --upgrade pip && pip install -r requirements.txt

RUN if [ "$INSTALL_ML" = "true" ]; then \
      pip install torch torchvision --index-url https://download.pytorch.org/whl/cpu && \
      pip install --no-deps ultralytics && \
      pip install pyyaml requests matplotlib tqdm psutil py-cpuinfo ultralytics-thop "transformers>=4.48.0" accelerate; \
    fi

COPY src ./src
RUN pip install --no-deps -e .

RUN mkdir -p /app/uploads /app/models

EXPOSE 8000

CMD ["uvicorn", "cattle_weight.api.main:app", "--host", "0.0.0.0", "--port", "8000"]
