"""API tests for /api/v1/health, /api/v1/predict stub, and /api/v1/animals."""

from __future__ import annotations

from collections.abc import Generator
from io import BytesIO
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from PIL import Image
from sqlmodel import Session, SQLModel, create_engine

from cattle_weight.api import routes
from cattle_weight.api.config import Settings, get_settings
from cattle_weight.api.db import get_session
from cattle_weight.api.main import create_app
from cattle_weight.pipeline.predict import is_valid_png_base64


def _make_test_jpeg_bytes() -> bytes:
    buf = BytesIO()
    Image.new("RGB", (64, 64), color=(120, 80, 40)).save(buf, format="JPEG")
    return buf.getvalue()


@pytest.fixture()
def client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Generator[TestClient, None, None]:
    """Create a TestClient backed by an isolated SQLite DB and temp upload folder."""
    db_path = tmp_path / "test.db"
    upload_dir = tmp_path / "uploads"
    test_engine = create_engine(
        f"sqlite:///{db_path}",
        connect_args={"check_same_thread": False},
    )
    test_settings = Settings(
        database_url=f"sqlite:///{db_path}",
        upload_dir=upload_dir,
        app_version="0.1.0-test",
    )

    from cattle_weight.api import models  # noqa: F401

    SQLModel.metadata.create_all(test_engine)

    def _override_session() -> Generator[Session, None, None]:
        with Session(test_engine) as session:
            yield session

    monkeypatch.setattr(routes, "check_db_connection", lambda: True)
    monkeypatch.setattr("cattle_weight.api.main.init_db", lambda: None)
    monkeypatch.setattr("cattle_weight.api.main.get_settings", lambda: test_settings)

    app = create_app()
    app.dependency_overrides[get_session] = _override_session
    app.dependency_overrides[get_settings] = lambda: test_settings

    with TestClient(app) as test_client:
        yield test_client


def test_health_ok(client: TestClient) -> None:
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    data = response.json()
    assert data == {
        "status": "ok",
        "version": "0.1.0-test",
        "database": "connected",
    }


def test_predict_stub_and_animal_linking(client: TestClient, tmp_path: Path) -> None:
    animal_resp = client.post("/api/v1/animals", json={"tag": "COW-001", "breed": "Sahiwal"})
    assert animal_resp.status_code == 201
    animal_id = animal_resp.json()["id"]

    predict_resp = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "6.0", "animal_id": str(animal_id)},
        files={"image": ("cow.jpg", _make_test_jpeg_bytes(), "image/jpeg")},
    )
    assert predict_resp.status_code == 200
    body = predict_resp.json()
    assert body["animal_id"] == animal_id
    assert body["measurement_id"] is not None
    assert body["weight_kg"] > 0
    assert body["sticker"]["found"] is True
    assert is_valid_png_base64(body["overlay_png_base64"])
    assert body["model_version"] == "stub_v0"

    saved_files = list((tmp_path / "uploads").iterdir())
    assert len(saved_files) == 1

    detail_resp = client.get(f"/api/v1/animals/{animal_id}")
    assert detail_resp.status_code == 200
    detail = detail_resp.json()
    assert len(detail["measurements"]) == 1
    assert detail["measurements"][0]["predicted_kg"] == body["weight_kg"]


def test_predict_rejects_invalid_image(client: TestClient) -> None:
    response = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "5.0"},
        files={"image": ("not_an_image.txt", b"hello world", "text/plain")},
    )
    assert response.status_code == 422
    assert response.json()["detail"]["code"] == "INVALID_IMAGE"


def test_animals_duplicate_tag_returns_409(client: TestClient) -> None:
    first = client.post("/api/v1/animals", json={"tag": "COW-002"})
    assert first.status_code == 201
    second = client.post("/api/v1/animals", json={"tag": "COW-002"})
    assert second.status_code == 409


def test_predict_maps_pipeline_error_to_422(client: TestClient) -> None:
    from cattle_weight.pipeline.predict import PipelineError

    class _FailingPipeline:
        def predict_image(self, image_bgr: object, sticker_diameter_cm: float) -> object:
            raise PipelineError("STICKER_NOT_FOUND", "No sticker found.")

    client.app.state.pipeline = _FailingPipeline()
    response = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "5.0"},
        files={"image": ("cow.jpg", _make_test_jpeg_bytes(), "image/jpeg")},
    )
    assert response.status_code == 422
    assert response.json()["detail"]["code"] == "STICKER_NOT_FOUND"
