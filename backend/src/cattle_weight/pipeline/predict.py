"""Stub and inference entrypoints for cattle weight estimation."""

from __future__ import annotations

import base64
from dataclasses import dataclass

# Valid 1x1 transparent PNG so mobile clients can decode the stub overlay safely.
_STUB_OVERLAY_PNG_BASE64 = (
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
)


@dataclass(frozen=True)
class StubPrediction:
    """Container matching the final /api/v1/predict response payload."""

    weight_kg: float
    sticker: dict[str, float | bool]
    measurements_cm: dict[str, float]
    overlay_png_base64: str
    timing_ms: dict[str, int]
    model_version: str


def predict_stub(sticker_diameter_cm: float, model_version: str = "stub_v0") -> StubPrediction:
    """Return a deterministic fake weight response matching the production schema.

    Args:
        sticker_diameter_cm: Physical diameter of the reference sticker in cm.
        model_version: Model version tag reported by the API.
    """
    reference_cm = 4.4
    scale_factor = round(100.0 * (sticker_diameter_cm / reference_cm) / 30.0, 2)
    return StubPrediction(
        weight_kg=268.4,
        sticker={
            "found": True,
            "radius_px": 30.0,
            "scale_factor": scale_factor,
        },
        measurements_cm={
            "heart_girth": 148.2,
            "body_length": 128.5,
            "withers_height": 112.0,
            "hip_height": 115.3,
        },
        overlay_png_base64=_STUB_OVERLAY_PNG_BASE64,
        timing_ms={
            "sticker": 1,
            "segmentation": 1,
            "pose": 1,
            "depth": 0,
            "features": 1,
            "regression": 1,
        },
        model_version=model_version,
    )


def is_valid_png_base64(payload: str) -> bool:
    """Verify that a base64 string decodes to a PNG signature."""
    try:
        raw = base64.b64decode(payload, validate=True)
    except Exception:
        return False
    return raw.startswith(b"\x89PNG\r\n\x1a\n")
