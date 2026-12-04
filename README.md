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
├── backend/   # FastAPI API + shared DIP/ML inference package (src layout), Dockerfile, tests/
├── ml/        # Kaggle training & experiment notebooks
├── app/       # Flutter mobile app (built in a later task)
├── docs/      # Project guide, figures, PROGRESS, DECISIONS, ROADMAP, PLAN
├── docker-compose.yml
├── .env.example
└── AGENTS.md
```

## Quick Start (Backend + Postgres)
```bash
cp .env.example .env
docker compose up --build -d
curl http://localhost:8000/api/v1/health
```
Interactive API docs: http://localhost:8000/docs

## Documentation
- Project specification: [docs/Cattle_Weight_Project_Guide.md](docs/Cattle_Weight_Project_Guide.md)
- Progress & next step: [docs/PROGRESS.md](docs/PROGRESS.md)
- Architecture decisions: [docs/DECISIONS.md](docs/DECISIONS.md)
- Roadmap: [docs/ROADMAP.md](docs/ROADMAP.md)
