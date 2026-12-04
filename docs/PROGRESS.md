# Progress
Last updated: 2026-12-04 18:01 PKT
Current phase / day: Phase 0 — Kaggle 00_data_split Complete -> Running 01_sticker & 02_yolo_seg

## Done
- **Task 1 Complete:** Repository skeleton, shared memory docs, FastAPI + SQLModel backend, `docker-compose.yml` verified live, Ruff & pytest clean, GitHub Actions CI green (`M-Talal-Khan/cattle-weight`)
- **Full DIP & ML Pipeline (`backend/src/cattle_weight/pipeline/`):** `sticker.py`, `pointcloud.py`, `features.py` (34 2D + 24 3D), `pose_utils.py` (44 pose features with B3/B4 numbered keypoint handling), `regression.py`, `predict.py` (25/25 `pytest` passed)
- **Flutter App (`app/`):** `CattleWeight` (`com.talal.cattleweight`) scaffolded (`flutter analyze` clean, `flutter test` 2/2 passed)
- **Kaggle `00_data_split` Verified:** Matched 4,548 side-view images (`2,603` B3, `1,945` B4, `0` unmatched), generated animal-grouped `split.csv`, and locked exact `Pixel/` mask paths (`___fuse.png`) and RGB colors (`[255, 30, 249]` cow, `[0, 117, 255]` sticker, `[0, 255, 193]` background) into `01`–`05` notebooks

## In progress
- Kaggle Training Pipeline: exact next step: Save `00_data_split` output version on Kaggle, then run `01_sticker.ipynb` (CPU) and `02_yolo_seg.ipynb` (GPU T4)

## Blockers / open questions
- After Kaggle training (`01` → `06`) finishes: deploy `seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib` into `models/`, then continue Flutter app enhancements + add user management and authentication.
- `flutter doctor` reported unaccepted Android SDK licenses (`flutter doctor --android-licenses` needed before Android APK builds).

## Notes for the next session
- All backend `pytest` tests and `ruff` checks pass locally; `flutter analyze` and `flutter test` pass.
- Do NOT download the ~48 GB Acme AI dataset locally — all training runs on Kaggle Notebooks cloning `M-Talal-Khan/cattle-weight`.
