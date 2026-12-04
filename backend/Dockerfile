FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

COPY requirements.txt pyproject.toml ./
RUN pip install --upgrade pip && pip install -r requirements.txt

COPY src ./src
RUN pip install --no-deps -e .

RUN mkdir -p /app/uploads

EXPOSE 8000

CMD ["uvicorn", "cattle_weight.api.main:app", "--host", "0.0.0.0", "--port", "8000"]
