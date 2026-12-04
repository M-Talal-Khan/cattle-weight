# Progress
Last updated: 2026-12-04 16:21 PKT
Current phase / day: Phase 0, 1-Day Sprint (DIP Core Ready -> Kaggle Data & Training)

## Done
- **Task 1 Complete:** Repository skeleton, shared memory docs, FastAPI + SQLModel backend, `docker-compose.yml` verified live, Ruff & pytest clean, GitHub Actions CI green (`M-Talal-Khan/cattle-weight`)
- Implemented and unit-tested `pipeline/sticker.py` (HSV thresholding, morphology, circularity filter, Hough fallback, area-equivalent radius, target scale factor) — 4 synthetic tests passing
- Implemented and unit-tested `pipeline/features.py` (34 2D shape features: BC, HM, SDCPC, CH, BAS, CCS + scale-normalization rules) — 3 synthetic shape tests passing

## In progress
- 1-Day Sprint: exact next step: confirm 1-day cuts (cut Depth Pro as future work + confirm YOLOv8-pose vs. MMPose) and start Kaggle `00_data_split.ipynb` + `02_yolo_seg.ipynb`

## Blockers / open questions
- Confirm cutting **Depth Pro** (Cut #1, report as future work) to fit 1-day deadline
- Confirm **YOLOv8-pose** (recommended) vs. MMPose for keypoint stage
- `flutter doctor` reported unaccepted Android SDK licenses (`flutter doctor --android-licenses` needed before Android build)

## Notes for the next session
- All 11 `pytest` tests and `ruff` checks pass locally.
- Kaggle Notebooks will clone `https://github.com/M-Talal-Khan/cattle-weight.git` using a GitHub token stored in **Kaggle Secrets** and run `pip install -e backend/`.
