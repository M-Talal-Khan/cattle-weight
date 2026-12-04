"""NMI feature filtering, regression training, evaluation, and model bundling."""

from __future__ import annotations

import math
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import joblib
import numpy as np
import pandas as pd
from scipy.stats import entropy
from sklearn.ensemble import RandomForestRegressor
from sklearn.linear_model import LassoCV, LinearRegression
from sklearn.metrics import mean_absolute_error, mean_absolute_percentage_error, r2_score
from sklearn.preprocessing import StandardScaler


def _discretize_equal_freq(values: np.ndarray, n_bins: int = 10) -> np.ndarray:
    """Discretize a 1D numeric array into up to n_bins equal-frequency bins."""
    arr = np.asarray(values, dtype=np.float64)
    if arr.size == 0 or np.all(arr == arr[0]):
        return np.zeros(arr.shape, dtype=int)
    ranks = pd.Series(arr).rank(method="first")
    bins = pd.qcut(ranks, q=min(n_bins, len(arr)), labels=False, duplicates="drop")
    return np.asarray(bins, dtype=int)


def compute_nmi(x: np.ndarray, y: np.ndarray, n_bins: int = 10) -> float:
    """Compute Normalized Mutual Information: I(X; Y) / (H(X) + H(Y))."""
    x_disc = _discretize_equal_freq(x, n_bins=n_bins)
    y_disc = _discretize_equal_freq(y, n_bins=n_bins)

    _, x_counts = np.unique(x_disc, return_counts=True)
    _, y_counts = np.unique(y_disc, return_counts=True)
    hx = float(entropy(x_counts))
    hy = float(entropy(y_counts))
    if hx + hy <= 0.0:
        return 0.0

    # Joint entropy H(X, Y) -> I(X; Y) = H(X) + H(Y) - H(X, Y)
    joint_pairs = np.column_stack([x_disc, y_disc])
    _, xy_counts = np.unique(joint_pairs, axis=0, return_counts=True)
    hxy = float(entropy(xy_counts))
    mi = max(0.0, hx + hy - hxy)
    return float(mi / (hx + hy))


def select_features_nmi(
    features_df: pd.DataFrame,
    target_y: np.ndarray | pd.Series,
    *,
    n_bins: int = 10,
    threshold: float = 0.0,
) -> tuple[list[str], dict[str, float]]:
    """Filter features with NMI > threshold using the training split only."""
    y_arr = np.asarray(target_y, dtype=np.float64)
    scores: dict[str, float] = {}
    selected: list[str] = []
    for col in features_df.columns:
        score = compute_nmi(features_df[col].to_numpy(), y_arr, n_bins=n_bins)
        scores[col] = score
        if score > threshold:
            selected.append(col)
    return selected, scores


def evaluate_regression(y_true: np.ndarray, y_pred: np.ndarray) -> dict[str, float]:
    """Compute MAE (kg), MAPE (%), R^2, and RMSE (kg)."""
    yt = np.asarray(y_true, dtype=np.float64)
    yp = np.asarray(y_pred, dtype=np.float64)
    rmse = float(math.sqrt(float(np.mean((yt - yp) ** 2))))
    return {
        "mae": float(mean_absolute_error(yt, yp)),
        "mape": float(mean_absolute_percentage_error(yt, yp) * 100.0),
        "r2": float(r2_score(yt, yp)),
        "rmse": rmse,
    }


def heart_girth_baseline_kg(heart_girth_cm: np.ndarray, body_length_cm: np.ndarray) -> np.ndarray:
    """Classical Schaeffer heart girth formula: (HG_in^2 * BL_in) / 300 converted to kg."""
    hg_in = np.asarray(heart_girth_cm, dtype=np.float64) / 2.54
    bl_in = np.asarray(body_length_cm, dtype=np.float64) / 2.54
    lbs = (hg_in**2) * bl_in / 300.0
    return lbs * 0.45359237


@dataclass
class RegressionBundle:
    """Serializable inference artifact pairing NMI feature order, scaler, and LASSO model."""

    selected_features: list[str]
    scaler: StandardScaler
    model: Any
    training_sticker_cm: float = 4.4
    model_version: str = "lasso_b3_v1"

    def predict_row(self, feature_dict: dict[str, float]) -> float:
        """Predict cattle weight (kg) from a single extracted feature dictionary."""
        missing = [name for name in self.selected_features if name not in feature_dict]
        if missing:
            raise ValueError(f"Missing required features for prediction: {missing[:5]}")
        vec = np.array([[float(feature_dict[name]) for name in self.selected_features]])
        scaled = self.scaler.transform(vec)
        return float(self.model.predict(scaled)[0])


def save_bundle(bundle: RegressionBundle, path: str | Path) -> Path:
    """Persist a RegressionBundle with joblib."""
    out = Path(path)
    out.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(bundle, out)
    return out


def load_bundle(path: str | Path) -> RegressionBundle:
    """Load a RegressionBundle saved by save_bundle."""
    bundle = joblib.load(path)
    if not isinstance(bundle, RegressionBundle):
        raise TypeError(f"Expected RegressionBundle in {path}, got {type(bundle)}")
    return bundle


def fit_lasso_bundle(
    X_train: pd.DataFrame,
    y_train: np.ndarray | pd.Series,
    *,
    training_sticker_cm: float = 4.4,
    model_version: str = "lasso_b3_v1",
    n_bins: int = 10,
    nmi_threshold: float = 0.0,
    cv: int = 5,
    random_state: int = 42,
) -> tuple[RegressionBundle, dict[str, float]]:
    """Run NMI filtering, fit StandardScaler + LassoCV on train split, and return bundle."""
    y_arr = np.asarray(y_train, dtype=np.float64)
    selected, scores = select_features_nmi(X_train, y_arr, n_bins=n_bins, threshold=nmi_threshold)
    if not selected:
        selected = list(X_train.columns)

    scaler = StandardScaler()
    x_scaled = scaler.fit_transform(X_train[selected].to_numpy(dtype=np.float64))
    lasso = LassoCV(cv=cv, random_state=random_state, max_iter=10000).fit(x_scaled, y_arr)

    bundle = RegressionBundle(
        selected_features=selected,
        scaler=scaler,
        model=lasso,
        training_sticker_cm=training_sticker_cm,
        model_version=model_version,
    )
    return bundle, scores


def fit_comparison_models(
    X_train: pd.DataFrame,
    y_train: np.ndarray | pd.Series,
    selected_features: list[str],
    *,
    random_state: int = 42,
) -> tuple[StandardScaler, dict[str, Any]]:
    """Fit OLS, LassoCV, and RandomForestRegressor on NMI-selected training features."""
    y_arr = np.asarray(y_train, dtype=np.float64)
    scaler = StandardScaler()
    x_scaled = scaler.fit_transform(X_train[selected_features].to_numpy(dtype=np.float64))

    models = {
        "OLS": LinearRegression().fit(x_scaled, y_arr),
        "LASSO": LassoCV(cv=5, random_state=random_state, max_iter=10000).fit(x_scaled, y_arr),
        "RandomForest": RandomForestRegressor(
            n_estimators=200, random_state=random_state, n_jobs=-1
        ).fit(x_scaled, y_arr),
    }
    return scaler, models
