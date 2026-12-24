#!/usr/bin/env bash
set -euo pipefail

# Deploy your own free serverless KiloMoo backend on Modal (T4 GPU, $30/mo free credits).
#
# Usage:
#   ./scripts/deploy_modal.sh
#   ./scripts/deploy_modal.sh "postgresql://user:pass@host/neondb?sslmode=require"

DATABASE_URL="${1:-${DATABASE_URL:-}}"
APP_NAME="${KILOMOO_MODAL_APP_NAME:-kilomoo-api}"
SECRET_NAME="${KILOMOO_MODAL_SECRET_NAME:-kilomoo-secrets}"
GPU_TYPE="${KILOMOO_MODAL_GPU:-T4}"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo ""
echo "=== KiloMoo: Bring Your Own Free Modal Server ==="

if [[ -x "backend/.venv/bin/modal" ]]; then
  MODAL_BIN="backend/.venv/bin/modal"
elif command -v modal >/dev/null 2>&1; then
  MODAL_BIN="$(command -v modal)"
else
  echo "Installing Modal CLI..."
  python3 -m pip install --upgrade modal
  MODAL_BIN="$(command -v modal)"
fi

echo ""
echo "[1/4] Checking Modal login..."
if ! "$MODAL_BIN" profile current >/dev/null 2>&1; then
  echo "Opening browser to sign in to Modal..."
  "$MODAL_BIN" setup
else
  echo "Signed in as Modal workspace: $("$MODAL_BIN" profile current)"
fi

if [[ ! -f "models/seg_best.pt" || ! -f "models/pose_best.pt" ]]; then
  echo ""
  echo "[Note] Trained weights not found in models/. Backend will deploy in stub mode until you place seg_best.pt, pose_best.pt, and regression_bundle.joblib in models/ and re-run this script."
fi

if [[ -z "$DATABASE_URL" ]]; then
  DATABASE_URL="sqlite:////app/uploads/kilomoo.db"
  export KILOMOO_DB_MODE="sqlite"
  echo ""
  echo "[2/4] Database mode: SQLite on persistent Modal Volume (1-account setup)."
else
  export KILOMOO_DB_MODE="postgres"
  echo ""
  echo "[2/4] Database mode: External PostgreSQL (Neon / custom)."
fi

JWT_SECRET="$(python3 -c 'import secrets; print(secrets.token_urlsafe(32))')"
echo "Creating/updating Modal secret '$SECRET_NAME'..."
"$MODAL_BIN" secret create "$SECRET_NAME" --force \
  "DATABASE_URL=$DATABASE_URL" \
  "JWT_SECRET_KEY=$JWT_SECRET"

export KILOMOO_MODAL_APP_NAME="$APP_NAME"
export KILOMOO_MODAL_SECRET_NAME="$SECRET_NAME"
export KILOMOO_MODAL_GPU="$GPU_TYPE"

echo ""
echo "[3/4] Deploying '$APP_NAME' to Modal ($GPU_TYPE GPU)..."
OUTPUT="$("$MODAL_BIN" deploy deploy/modal_app.py 2>&1 | tee /dev/tty)"

LIVE_URL="$(printf '%s\n' "$OUTPUT" | grep -Eo 'https://[a-zA-Z0-9.-]+\.modal\.run' | head -n1 || true)"
echo ""
if [[ -n "$LIVE_URL" ]]; then
  ENCODED="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$LIVE_URL")"
  echo "[4/4] Deployment Complete!"
  echo "--------------------------------------------------------------"
  echo "Your Modal API URL:    $LIVE_URL"
  echo "Health Check URL:      $LIVE_URL/api/v1/health"
  echo "1-Click Web Pairing:   https://kilomoo.vercel.app/?server=$ENCODED"
  echo "--------------------------------------------------------------"
  echo "On Android APK: Open Settings -> Advanced Server & AI Memory -> Server URL,"
  echo "paste your Modal API URL above, then tap Save & Test Connection."
else
  echo "[4/4] Deployed! Copy the https://*.modal.run URL printed above and paste it into KiloMoo Settings -> Advanced Server & AI Memory."
fi
