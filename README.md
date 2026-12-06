# KiloMoo — Cattle Weight Prediction

Estimate cattle live weight (kg, lb, Maund, Stone, or Quintal) from a single side-view photograph containing a circular reference sticker.

## Pipeline Overview
1. **Sticker detection & scaling (DIP):** HSV thresholding, contour circularity, and area-equivalent radius normalization.
2. **Segmentation (DL):** Fine-tuned YOLOv8-seg (`ultralytics`) for cow binary mask + bounding box.
3. **Pose estimation (DL):** Anatomical keypoints (YOLOv8-pose recommended; MMPose optional).
4. **Depth & point cloud (DL + DIP):** Depth Pro (`apple/DepthPro-hf`) on the masked cow, pinhole projection, 2% downsampling, Otsu z-cleaning.
5. **Shape & body features (DIP):** Body measurements, keypoint distances, Hu moments, centroid signatures, convex hull, beam angles, chain codes.
6. **Feature selection & regression (ML):** NMI > 0 filtering + `StandardScaler` + `LassoCV` (compared against heart girth formula, OLS, Random Forest).
7. **Deployment:** FastAPI + PostgreSQL 16 (Docker Compose) + Flutter mobile app.

## Project Structure
```text
cattle-weight/
├── backend/   # FastAPI API + JWT Auth + shared DIP/ML inference package (src layout), tests/
├── ml/        # Kaggle training & batch/custom test notebooks (00 → 08)
├── app/       # Unified Apple HIG Flutter app (Laptop Web + Android Mobile)
├── scripts/   # One-command local environment & Docker launcher (setup_local.ps1 / .sh)
├── models/    # Place downloaded seg_best.pt, pose_best.pt, regression_bundle.joblib here
├── docs/      # ARCHITECTURE, Cattle_Weight_Project_Guide, PROGRESS, DECISIONS, ROADMAP, PLAN
├── docker-compose.yml
├── .env.example
└── AGENTS.md
```

## Quick Start (Recommended Hybrid Mode for Windows Laptop & Viva)
1. Ensure `seg_best.pt`, `pose_best.pt`, and `regression_bundle.joblib` are in `models/`.
2. **One-Command Viva Launcher** *(starts Docker Postgres + Native FastAPI with Real AI Models + opens Flutter Web in Chrome)*:
   ```powershell
   .\scripts\start_demo.ps1
   ```
3. **Or Manual 3-Step Launch (if demonstrating each service step-by-step):**
   ```powershell
   # Terminal 1 — Start PostgreSQL 16 in Docker
   docker compose stop backend; docker compose up -d db

   # Terminal 2 — Start FastAPI natively in backend\.venv (loads YOLOv8 + Depth Pro + LASSO)
   $env:DATABASE_URL="postgresql+psycopg://cattle:cattle_dev_password@localhost:5432/cattle_weight"
   $env:MODELS_DIR="$PWD\models"; $env:UPLOAD_DIR="$PWD\uploads"
   .\backend\.venv\Scripts\python.exe -m uvicorn cattle_weight.api.main:app --host 0.0.0.0 --port 8000

   # Terminal 3 — Open the Apple HIG Flutter Web App in Chrome (or build Android APK)
   cd app
   flutter run -d chrome          # Laptop Web App (macOS/iPadOS sidebar layout)
   flutter build apk --release    # Android Mobile APK
   ```
   *(Full-container Docker mode is also available via `.\scripts\setup_local.ps1` or `bash scripts/setup_local.sh`.)*

Interactive API docs: http://localhost:8000/docs

## Documentation
- System & UI Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Project specification: [docs/Cattle_Weight_Project_Guide.md](docs/Cattle_Weight_Project_Guide.md)
- Report & Viva talking points: [docs/REPORT_VIVA_NOTES.md](docs/REPORT_VIVA_NOTES.md)
- Progress & next step: [docs/PROGRESS.md](docs/PROGRESS.md)
- Architecture decisions: [docs/DECISIONS.md](docs/DECISIONS.md)
- Roadmap: [docs/ROADMAP.md](docs/ROADMAP.md)
