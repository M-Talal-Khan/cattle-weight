"""API tests for Auth, 2-step Sticker Preview & Predict, Measurements, and User Isolation."""

from __future__ import annotations

from collections.abc import Generator
from io import BytesIO
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from PIL import Image, ImageDraw
from sqlmodel import Session, SQLModel, create_engine

from cattle_weight.api import routes
from cattle_weight.api.config import Settings, get_settings
from cattle_weight.api.db import get_session
from cattle_weight.api.main import create_app
from cattle_weight.pipeline.predict import is_valid_png_base64


def _make_test_jpeg_bytes() -> bytes:
    buf = BytesIO()
    img = Image.new("RGB", (240, 180), color=(110, 85, 65))
    draw = ImageDraw.Draw(img)
    # Draw a bright yellow circle so classical DIP sticker preview locks onto it even in stub mode
    draw.ellipse((100, 70, 144, 114), fill=(245, 225, 30))
    img.save(buf, format="JPEG")
    return buf.getvalue()


def _register_and_headers(
    client: TestClient,
    email: str = "talal@example.com",
    full_name: str = "Talal Khan",
    password: str = "secret123",
) -> dict[str, str]:
    resp = client.post(
        "/api/v1/auth/register",
        json={"email": email, "full_name": full_name, "password": password},
    )
    assert resp.status_code == 201
    token = resp.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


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
        app_version="0.2.0-test",
        jwt_secret_key="unit-test-jwt-secret-key-32bytes!",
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
    assert response.json() == {
        "status": "ok",
        "version": "0.2.0-test",
        "database": "connected",
        "mode": "stub",
    }


def test_auth_register_login_me_and_unauthorized_guard(client: TestClient) -> None:
    # Protected endpoints reject unauthenticated requests
    unauth = client.get("/api/v1/animals")
    assert unauth.status_code == 401

    headers = _register_and_headers(client, email="farmer1@example.com")

    # Duplicate email returns 409
    dup = client.post(
        "/api/v1/auth/register",
        json={"email": "FARMER1@example.com", "full_name": "Dup", "password": "secret123"},
    )
    assert dup.status_code == 409

    # Wrong password returns 401
    bad_login = client.post(
        "/api/v1/auth/login",
        json={"email": "farmer1@example.com", "password": "wrongpassword"},
    )
    assert bad_login.status_code == 401

    # Valid login + /auth/me
    ok_login = client.post(
        "/api/v1/auth/login",
        json={"email": "farmer1@example.com", "password": "secret123"},
    )
    assert ok_login.status_code == 200
    me = client.get("/api/v1/auth/me", headers=headers)
    assert me.status_code == 200
    assert me.json()["email"] == "farmer1@example.com"


def test_two_step_sticker_preview_predict_and_actual_weight_patch(
    client: TestClient, tmp_path: Path
) -> None:
    headers = _register_and_headers(client)
    animal_resp = client.post(
        "/api/v1/animals",
        json={"tag": "COW-001", "breed": "Sahiwal"},
        headers=headers,
    )
    assert animal_resp.status_code == 201
    animal_id = animal_resp.json()["id"]

    img_bytes = _make_test_jpeg_bytes()

    # Step 1: Sticker preview ("Calculating dimensions...")
    prev_resp = client.post(
        "/api/v1/predict/sticker-preview",
        data={"sticker_diameter_cm": "10.0"},
        files={"image": ("cow.jpg", img_bytes, "image/jpeg")},
        headers=headers,
    )
    assert prev_resp.status_code == 200
    prev = prev_resp.json()
    assert prev["sticker"]["found"] is True
    assert is_valid_png_base64(prev["preview_png_base64"])
    assert is_valid_png_base64(prev["zoom_png_base64"])

    # Step 2: Approved predict passing verified sticker coordinates
    predict_resp = client.post(
        "/api/v1/predict",
        data={
            "sticker_diameter_cm": "10.0",
            "animal_id": str(animal_id),
            "verified_center_x": str(prev["sticker"]["center_x"]),
            "verified_center_y": str(prev["sticker"]["center_y"]),
            "verified_radius_px": str(prev["sticker"]["radius_px"]),
        },
        files={"image": ("cow.jpg", img_bytes, "image/jpeg")},
        headers=headers,
    )
    assert predict_resp.status_code == 200
    body = predict_resp.json()
    assert body["animal_id"] == animal_id
    measurement_id = body["measurement_id"]
    assert measurement_id is not None
    assert is_valid_png_base64(body["overlay_png_base64"])

    # Patch actual scale weight
    patch_resp = client.patch(
        f"/api/v1/measurements/{measurement_id}",
        json={"actual_kg": 255.4},
        headers=headers,
    )
    assert patch_resp.status_code == 200
    assert patch_resp.json()["actual_kg"] == 255.4

    saved_files = list((tmp_path / "uploads").iterdir())
    assert len(saved_files) == 1

    # Animal summary reflects authoritative real scale weight (255.4) once logged
    animals_list = client.get("/api/v1/animals", headers=headers).json()
    assert animals_list[0]["measurement_count"] == 1
    assert animals_list[0]["latest_weight_kg"] == 255.4

    detail_resp = client.get(f"/api/v1/animals/{animal_id}", headers=headers)
    assert detail_resp.status_code == 200
    assert detail_resp.json()["measurements"][0]["actual_kg"] == 255.4


def test_cross_user_isolation_and_per_user_unique_tags(client: TestClient) -> None:
    headers_a = _register_and_headers(client, email="user_a@example.com")
    headers_b = _register_and_headers(client, email="user_b@example.com")

    # User A creates COW-100; duplicate for User A fails, but User B can also create COW-100
    r_a1 = client.post("/api/v1/animals", json={"tag": "COW-100"}, headers=headers_a)
    assert r_a1.status_code == 201
    r_a_dup = client.post("/api/v1/animals", json={"tag": "COW-100"}, headers=headers_a)
    assert r_a_dup.status_code == 409

    r_b1 = client.post("/api/v1/animals", json={"tag": "COW-100"}, headers=headers_b)
    assert r_b1.status_code == 201

    # User B cannot access User A's animal ID
    animal_a_id = r_a1.json()["id"]
    forbidden = client.get(f"/api/v1/animals/{animal_a_id}", headers=headers_b)
    assert forbidden.status_code == 404


def test_predict_rejects_invalid_image(client: TestClient) -> None:
    headers = _register_and_headers(client)
    response = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "5.0"},
        files={"image": ("not_an_image.txt", b"hello world", "text/plain")},
        headers=headers,
    )
    assert response.status_code == 422
    assert response.json()["detail"]["code"] == "INVALID_IMAGE"


def test_predict_maps_pipeline_error_to_422(client: TestClient) -> None:
    from cattle_weight.pipeline.predict import PipelineError

    class _FailingPipeline:
        bundle = type("B", (), {"training_sticker_cm": 4.4})()

        def predict_image(self, **kwargs: object) -> object:
            raise PipelineError("STICKER_NOT_FOUND", "No sticker found.")

    headers = _register_and_headers(client)
    client.app.state.pipeline = _FailingPipeline()
    response = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "5.0"},
        files={"image": ("cow.jpg", _make_test_jpeg_bytes(), "image/jpeg")},
        headers=headers,
    )
    assert response.status_code == 422
    assert response.json()["detail"]["code"] == "STICKER_NOT_FOUND"


def test_system_memory_endpoints_toggle_and_offload(client: TestClient) -> None:
    initial = client.get("/api/v1/system/memory")
    assert initial.status_code == 200
    assert initial.json()["memory_mode"] == "on_demand"

    # Mutating endpoints require authentication
    unauth = client.put(
        "/api/v1/system/memory",
        json={"memory_mode": "keep_loaded", "preload": False},
    )
    assert unauth.status_code == 401

    headers = _register_and_headers(client, email="mem@example.com")
    switched = client.put(
        "/api/v1/system/memory",
        json={"memory_mode": "keep_loaded", "preload": False},
        headers=headers,
    )
    assert switched.status_code == 200
    assert switched.json()["memory_mode"] == "keep_loaded"

    offloaded = client.post("/api/v1/system/memory/offload", headers=headers)
    assert offloaded.status_code == 200
    assert offloaded.json()["loaded_models"] == []


def test_cancel_prediction_aborts_and_leaves_no_measurement(client: TestClient) -> None:
    headers = _register_and_headers(client, email="cancel@example.com")

    class _CancelCheckPipeline:
        bundle = type("B", (), {"training_sticker_cm": 4.4})()

        def predict_image(self, *, cancel_event=None, **kwargs: object) -> object:
            from cattle_weight.pipeline.predict import PredictionCancelledError

            if cancel_event is not None and cancel_event.is_set():
                raise PredictionCancelledError()
            raise AssertionError("Expected pre-cancelled event")

    client.app.state.pipeline = _CancelCheckPipeline()
    cancel_resp = client.post("/api/v1/predict/cancel/req_abort_1", headers=headers)
    assert cancel_resp.status_code == 200

    pred_resp = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "20.0", "request_id": "req_abort_1"},
        files={"image": ("cow.jpg", _make_test_jpeg_bytes(), "image/jpeg")},
        headers=headers,
    )
    assert pred_resp.status_code == 499
    assert pred_resp.json()["detail"]["code"] == "CANCELLED"
    # Cancelled requests must never write a measurement row
    assert client.get("/api/v1/measurements", headers=headers).json() == []


def test_herd_management_crud_adg_target_and_quick_weigh_linking(client: TestClient) -> None:
    from datetime import UTC, datetime, timedelta

    headers = _register_and_headers(client, email="herd@example.com")

    # 1. Create animal with full herd management fields
    created_resp = client.post(
        "/api/v1/animals",
        json={
            "tag": "BULL-201",
            "breed": "Sahiwal",
            "category": "Bull / Steer",
            "status": "active",
            "target_weight_kg": 400.0,
            "notes": "Pen A - fattening ration",
        },
        headers=headers,
    )
    assert created_resp.status_code == 201
    animal = created_resp.json()
    animal_id = animal["id"]
    assert animal["category"] == "Bull / Steer"
    assert animal["target_weight_kg"] == 400.0
    assert animal["status"] == "active"

    # 2. Log backdated purchase weight (20 days ago at 300 kg) + today's weight (320 kg)
    now = datetime.now(UTC)
    twenty_days_ago = (now - timedelta(days=20)).isoformat()
    m1 = client.post(
        f"/api/v1/animals/{animal_id}/measurements",
        json={
            "weight_kg": 300.0,
            "notes": "Initial purchase scale weight",
            "recorded_at": twenty_days_ago,
        },
        headers=headers,
    )
    assert m1.status_code == 201
    assert m1.json()["is_manual"] is True

    m2 = client.post(
        f"/api/v1/animals/{animal_id}/measurements",
        json={
            "weight_kg": 320.0,
            "notes": "20-day checkup",
            "recorded_at": now.isoformat(),
        },
        headers=headers,
    )
    assert m2.status_code == 201

    # 3. Verify ADG (+1.0 kg/day), total gain (+20 kg), and target days (~80 days to 400 kg)
    detail = client.get(f"/api/v1/animals/{animal_id}", headers=headers).json()
    assert detail["starting_weight_kg"] == 300.0
    assert detail["latest_weight_kg"] == 320.0
    assert detail["total_gain_kg"] == 20.0
    assert detail["recent_change_kg"] == 20.0
    assert detail["avg_daily_gain_kg"] == pytest.approx(1.0, abs=0.05)
    assert detail["avg_gain_per_checkup_kg"] == 20.0
    assert detail["estimated_days_to_target"] == pytest.approx(80, abs=2)

    # Editing a manual weight entry updates its value & date cleanly
    edited_m2 = client.patch(
        f"/api/v1/measurements/{m2.json()['id']}",
        json={"weight_kg": 330.0, "notes": "Corrected scale reading"},
        headers=headers,
    )
    assert edited_m2.status_code == 200
    assert edited_m2.json()["predicted_kg"] == 330.0
    assert edited_m2.json()["actual_kg"] == 330.0
    updated_detail = client.get(f"/api/v1/animals/{animal_id}", headers=headers).json()
    assert updated_detail["latest_weight_kg"] == 330.0
    assert updated_detail["total_gain_kg"] == 30.0
    assert updated_detail["avg_daily_gain_kg"] == pytest.approx(1.5, abs=0.05)

    # Standalone manual weight endpoint (/measurements/manual) works linked or unlinked
    unlinked_manual = client.post(
        "/api/v1/measurements/manual",
        json={"weight_kg": 215.0, "notes": "Tape formula"},
        headers=headers,
    )
    assert unlinked_manual.status_code == 201
    assert unlinked_manual.json()["is_manual"] is True
    assert client.delete(
        f"/api/v1/measurements/{unlinked_manual.json()['id']}",
        headers=headers,
    ).status_code == 204

    # 4. Run an unlinked Quick Weigh, then link it to BULL-201 via PATCH /measurements/{id}
    quick_pred = client.post(
        "/api/v1/predict",
        data={"sticker_diameter_cm": "20.0"},
        files={"image": ("cow.jpg", _make_test_jpeg_bytes(), "image/jpeg")},
        headers=headers,
    )
    assert quick_pred.status_code == 200
    quick_mid = quick_pred.json()["measurement_id"]

    linked = client.patch(
        f"/api/v1/measurements/{quick_mid}",
        json={"animal_id": animal_id, "notes": "Linked from quick weigh"},
        headers=headers,
    )
    assert linked.status_code == 200
    assert linked.json()["animal_id"] == animal_id
    assert linked.json()["notes"] == "Linked from quick weigh"

    # Saved photo endpoint serves the uploaded image
    photo_resp = client.get(f"/api/v1/measurements/{quick_mid}/image", headers=headers)
    assert photo_resp.status_code == 200

    # Delete the test photo measurement
    del_m = client.delete(f"/api/v1/measurements/{quick_mid}", headers=headers)
    assert del_m.status_code == 204

    # 5. Edit animal profile (update status, target, tag)
    patched_animal = client.patch(
        f"/api/v1/animals/{animal_id}",
        json={
            "tag": "BULL-201A",
            "status": "ready_for_sale",
            "target_weight_kg": 330.0,
        },
        headers=headers,
    )
    assert patched_animal.status_code == 200
    assert patched_animal.json()["tag"] == "BULL-201A"
    assert patched_animal.json()["status"] == "ready_for_sale"
    assert patched_animal.json()["estimated_days_to_target"] == 0

    # 6. Delete animal keeping measurements (detaches animal_id to None)
    del_a = client.delete(f"/api/v1/animals/{animal_id}", headers=headers)
    assert del_a.status_code == 204
    assert client.get(f"/api/v1/animals/{animal_id}", headers=headers).status_code == 404
    remaining = client.get("/api/v1/measurements", headers=headers).json()
    assert len(remaining) == 2
    assert all(r["animal_id"] is None for r in remaining)


def test_legacy_db_column_upgrade_idempotent(tmp_path: Path) -> None:
    from sqlalchemy import inspect, text

    from cattle_weight.api.db import _upgrade_legacy_columns

    legacy_db = tmp_path / "legacy.db"
    eng = create_engine(f"sqlite:///{legacy_db}")
    with eng.begin() as conn:
        conn.execute(text("CREATE TABLE users (id INTEGER PRIMARY KEY)"))
        conn.execute(
            text("CREATE TABLE animals (id INTEGER PRIMARY KEY, tag VARCHAR(64) NOT NULL)")
        )
        conn.execute(
            text(
                "CREATE TABLE measurements ("
                "id INTEGER PRIMARY KEY, predicted_kg FLOAT NOT NULL)"
            )
        )

    _upgrade_legacy_columns(eng)
    # Second call must be a safe no-op
    _upgrade_legacy_columns(eng)

    insp = inspect(eng)
    animal_cols = {c["name"] for c in insp.get_columns("animals")}
    meas_cols = {c["name"] for c in insp.get_columns("measurements")}
    assert {"user_id", "category", "status", "target_weight_kg", "notes"}.issubset(animal_cols)
    assert {"user_id", "notes", "is_manual"}.issubset(meas_cols)


def test_async_prediction_job_submit_poll_and_isolation(client: TestClient) -> None:
    headers_a = _register_and_headers(client, email="async_a@example.com")
    headers_b = _register_and_headers(client, email="async_b@example.com")
    animal_id = client.post(
        "/api/v1/animals",
        json={"tag": "ASYNC-101"},
        headers=headers_a,
    ).json()["id"]

    start_resp = client.post(
        "/api/v1/predict/async",
        data={
            "sticker_diameter_cm": "20.0",
            "animal_id": str(animal_id),
            "verified_center_x": "120.0",
            "verified_center_y": "90.0",
            "verified_radius_px": "22.0",
            "request_id": "async_req_1",
        },
        files={"image": ("cow.jpg", _make_test_jpeg_bytes(), "image/jpeg")},
        headers=headers_a,
    )
    assert start_resp.status_code == 202
    job_id = start_resp.json()["job_id"]
    assert start_resp.json()["request_id"] == "async_req_1"

    # Other users cannot read User A's prediction job
    assert client.get(f"/api/v1/predict/jobs/{job_id}", headers=headers_b).status_code == 404

    # TestClient executes FastAPI BackgroundTasks before returning, so polling returns completed!
    poll_resp = client.get(f"/api/v1/predict/jobs/{job_id}", headers=headers_a)
    assert poll_resp.status_code == 200
    polled = poll_resp.json()
    assert polled["status"] == "completed"
    assert polled["result"]["animal_id"] == animal_id
    assert polled["result"]["measurement_id"] is not None
    assert is_valid_png_base64(polled["result"]["overlay_png_base64"])

    # Animal summary already contains the auto-saved measurement
    animal_detail = client.get(f"/api/v1/animals/{animal_id}", headers=headers_a).json()
    assert animal_detail["measurement_count"] == 1


