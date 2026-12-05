#!/usr/bin/env bash
# One-Command Local Setup & Launcher for CattleWeight (macOS / Linux)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "=== CattleWeight Local Environment Setup ==="

if [ ! -f .env ]; then
  cp .env.example .env
  echo "[OK] Created .env from .env.example"
fi

INSTALL_ML="true"
for f in seg_best.pt pose_best.pt regression_bundle.joblib; do
  if [ ! -f "models/$f" ]; then
    INSTALL_ML="false"
    echo "[INFO] models/$f not found yet — starting in Demo Stub Mode."
  fi
done

if grep -q "^INSTALL_ML=" .env; then
  sed -i.bak "s/^INSTALL_ML=.*/INSTALL_ML=$INSTALL_ML/" .env && rm -f .env.bak
else
  printf "\nINSTALL_ML=%s\n" "$INSTALL_ML" >> .env
fi

echo "Starting Docker Compose (PostgreSQL 16 + FastAPI on http://localhost:8000)..."
docker compose up --build -d

echo "[READY] Backend API: http://localhost:8000/docs"
echo "  • Run Laptop Web App:  (cd app && flutter run -d chrome)"
echo "  • Build Android APK:   (cd app && flutter build apk --release)"
