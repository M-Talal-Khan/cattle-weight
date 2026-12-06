"""Download 6 unseen B3 test-split cattle photos (~2 MB total) from Kaggle for local testing.

Never downloads the ~48 GB dataset — fetches only individual side-view test JPGs!

Usage (PowerShell):
  $env:KAGGLE_USERNAME = "your_kaggle_username"
  $env:KAGGLE_KEY = "your_kaggle_api_key"
  .\\backend\\.venv\\Scripts\\python.exe scripts\\download_sample_cows.py
"""

from __future__ import annotations

import os
import subprocess
import sys
import urllib.parse
from pathlib import Path

DATASET = "sadhliroomyprime/cattle-weight-detection-model-dataset-12k"
BASE_INNER = (
    "www.acmeai.tech Dataset - BMGF-LivestockWeight-CV/Vector/B3/Side/data/images"
)
SAMPLE_FILES = [
    "103_s_110_F.jpg",
    "103_s_169_F.jpg",
    "103_s_233_F.jpg",
    "121_s_123_F.jpg",
    "121_s_135_F.jpg",
]


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    out_dir = repo_root / "sample_images"
    out_dir.mkdir(parents=True, exist_ok=True)

    kaggle_json = Path.home() / ".kaggle" / "kaggle.json"
    has_env = bool(
        (os.environ.get("KAGGLE_USERNAME") and os.environ.get("KAGGLE_KEY"))
        or os.environ.get("KAGGLE_API_TOKEN")
    )
    if not kaggle_json.is_file() and not has_env:
        print(
            "Kaggle credentials not set yet.\n"
            "Set $env:KAGGLE_USERNAME and $env:KAGGLE_KEY (from https://www.kaggle.com/settings -> API)\n"
            "or place kaggle.json in ~/.kaggle/kaggle.json, then re-run this script!"
        )
        sys.exit(1)

    subprocess.run([sys.executable, "-m", "pip", "install", "-q", "kaggle"], check=True)

    for fname in SAMPLE_FILES:
        remote_path = f"{BASE_INNER}/{fname}"
        print(f"Downloading {fname}...")
        subprocess.run(
            [
                sys.executable,
                "-m",
                "kaggle.cli",
                "datasets",
                "download",
                "-d",
                DATASET,
                "-f",
                remote_path,
                "-p",
                str(out_dir),
                "--force",
            ],
            check=False,
        )
        # Fallback URL-encoded path if Kaggle CLI expects %20
        if not (out_dir / fname).exists() and not (out_dir / f"{fname}.zip").exists():
            enc = urllib.parse.quote(remote_path)
            subprocess.run(
                [
                    sys.executable,
                    "-m",
                    "kaggle.cli",
                    "datasets",
                    "download",
                    "-d",
                    DATASET,
                    "-f",
                    enc,
                    "-p",
                    str(out_dir),
                    "--force",
                ],
                check=False,
            )

    print(f"Saved sample images to {out_dir}")


if __name__ == "__main__":
    main()
