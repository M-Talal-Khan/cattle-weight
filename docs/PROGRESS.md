# Progress
Last updated: 2026-12-05 10:56 PKT
Current phase / day: Phase 0 -> Phase 1 (Kaggle Training 00-06 Complete! Deploying Weights + Adding Auth & Flutter)

## Done
- **All 7 Kaggle Training & Evaluation Notebooks (`00` → `06`) Completed!**
  - `00-data-split`: 4,548 B3/B4 side-view images matched & grouped 70/15/15 split
  - `01-sticker`: Ground-truth sticker radii + DIP validation (`scales.csv`)
  - `02-yolo-seg`: Fine-tuned `yolov8s-seg` (`seg_best.pt`, `seg_eval.csv`)
  - `03-pose`: Fine-tuned `yolov8s-pose` (`pose_best.pt`)
  - `04-depth-pointcloud`: Masked Apple Depth Pro 3D point clouds (`pointclouds.zip`)
  - `05-features`: Full 102-feature extraction (`features_pred.csv`, `features_gt.csv`)
  - `06-regression`: NMI filtering + all 5 report experiments + `regression_bundle.joblib`
- **Backend & DIP/ML Pipeline:** 26/26 `pytest` tests + `ruff` clean
- **Flutter App (`app/`):** `CattleWeight` (`com.talal.cattleweight`) scaffolded & tested

## In progress
- Model Deployment & Auth/Flutter: exact next step: download `seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib` (+ `regression_results.csv`, `seg_eval.csv`) from Kaggle into `models/`, verify real pipeline in Docker, and build User Management & Auth + Flutter screens

## Blockers / open questions
- Waiting for Talal to drop the downloaded Kaggle artifacts into `models/` and confirm self-hosted FastAPI JWT + PostgreSQL Auth vs. external provider

## Notes for the next session
- Set `INSTALL_ML=true` in `.env` before `docker compose up --build -d` once `.pt` and `.joblib` files are placed in `models/`.
