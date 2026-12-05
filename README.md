# Cattle Weight Prediction

Estimate cattle live weight (kg) from a single side-view photograph containing a circular reference sticker.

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

## Quick Start (One-Command Local Setup)
1. *(Optional for Real AI Inference)* Download `seg_best.pt`, `pose_best.pt`, and `regression_bundle.joblib` from Kaggle (`02`, `03`, `06`) into `models/`.
2. Launch PostgreSQL 16 + FastAPI locally:
   ```powershell
   # Windows PowerShell (add -RunWeb to also open the Web App in Chrome)
   .\scripts\setup_local.ps1
   ```
   ```bash
   # macOS / Linux
   bash scripts/setup_local.sh
   ```
3. Run the unified Flutter client:
   ```bash
   cd app
   flutter run -d chrome          # Laptop Web App (macOS/iPadOS sidebar layout)
   flutter build apk --release    # Android Mobile APK
   ```
Interactive API docs: http://localhost:8000/docs

## Documentation
- System & UI Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Project specification: [docs/Cattle_Weight_Project_Guide.md](docs/Cattle_Weight_Project_Guide.md)
- Report & Viva talking points: [docs/REPORT_VIVA_NOTES.md](docs/REPORT_VIVA_NOTES.md)
- Progress & next step: [docs/PROGRESS.md](docs/PROGRESS.md)
- Architecture decisions: [docs/DECISIONS.md](docs/DECISIONS.md)
- Roadmap: [docs/ROADMAP.md](docs/ROADMAP.md)
