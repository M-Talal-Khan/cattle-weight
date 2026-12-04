"""Unit tests for NMI filtering, LASSO bundle serialization, and metrics."""

from __future__ import annotations

from pathlib import Path

import numpy as np
import pandas as pd
import pytest

from cattle_weight.pipeline.regression import (
    compute_nmi,
    evaluate_regression,
    fit_lasso_bundle,
    heart_girth_baseline_kg,
    load_bundle,
    save_bundle,
    select_features_nmi,
)


def test_nmi_drops_constant_feature_and_keeps_informative() -> None:
    rng = np.random.default_rng(42)
    x_good = np.linspace(10.0, 100.0, 120)
    y = 3.5 * x_good + rng.normal(0.0, 1.0, size=120)
    df = pd.DataFrame(
        {
            "informative": x_good,
            "constant": np.full(120, 7.0),
        }
    )

    assert compute_nmi(df["constant"].to_numpy(), y) == 0.0
    selected, scores = select_features_nmi(df, y)
    assert "informative" in selected
    assert "constant" not in selected
    assert scores["informative"] > 0.4


def test_fit_save_load_lasso_bundle(tmp_path: Path) -> None:
    rng = np.random.default_rng(7)
    n = 150
    f1 = rng.uniform(80.0, 180.0, size=n)
    f2 = rng.uniform(90.0, 160.0, size=n)
    df = pd.DataFrame({"f1": f1, "f2": f2, "const": np.ones(n)})
    y = 2.0 * f1 + 1.5 * f2 + 20.0 + rng.normal(0.0, 0.5, size=n)

    bundle, _ = fit_lasso_bundle(df, y, model_version="lasso_test_v1")
    assert "const" not in bundle.selected_features

    out_path = save_bundle(bundle, tmp_path / "bundle.joblib")
    reloaded = load_bundle(out_path)
    pred = reloaded.predict_row({"f1": 100.0, "f2": 100.0, "const": 1.0})
    assert pred == pytest.approx(370.0, abs=3.0)

    metrics = evaluate_regression(y, [reloaded.predict_row(row) for row in df.to_dict("records")])
    assert metrics["r2"] > 0.99
    assert metrics["mae"] < 2.0


def test_heart_girth_baseline_kg_plausible_range() -> None:
    # ~175 cm girth, ~145 cm length -> roughly ~350-450 kg animal
    kg = heart_girth_baseline_kg(np.array([175.0]), np.array([145.0]))[0]
    assert 300.0 < kg < 500.0
