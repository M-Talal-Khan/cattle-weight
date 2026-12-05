# Product & Engineering Roadmap

## Phase 0 — University MVP (Current, 7 Days)
- FastAPI + PostgreSQL 16 (Docker Compose) with `/api/v1/health`, `/api/v1/predict` (stub → real), `/api/v1/animals`.
- Shared DIP/ML package (`backend/src/cattle_weight/pipeline/`) tested on synthetic shapes and reused directly in Kaggle notebooks (`pip install -e backend/`).
- Kaggle pipeline: animal-grouped B3/B4 split, sticker scaling, YOLOv8-seg, pose estimation, Depth Pro point clouds (cuttable if behind), DIP shape features, NMI filtering, LASSO/OLS/RF evaluation.
- Flutter app (`CattleWeight`, `com.talal.cattleweight`) consuming `/api/v1`.
- University DIP report, ablation results, and live demo.
- **Local install script (finalization):** `scripts/setup_local.ps1` / `.sh` to set up env, place downloaded models in `models/`, start Docker backend + DB, and run the Flutter app — all local. Include in report appendix.
- **Real-cow sticker calibration (later stage — agent MUST ask Talal before starting):** the dataset's training sticker size (4.4 cm) is an unverified estimate; displayed cm (e.g. heart girth ≈ 19 cm) suggest the true size is ~3–4× larger. Plan (sticker: dark yellow, ≥10 cm, red `+`): photograph a real cow with a known-diameter sticker + tape measurements (heart girth, height, body length) and/or scale weight → solve for the true `training_sticker_cm` → update the bundle/config → re-verify with `08_custom_image_test.ipynb`.

## Phase 1 — Play Store Beta & Multi-User Foundation
- Authentication via Firebase Auth or Supabase Auth.
- Per-user `animals` and `measurements` ownership + Alembic database migrations.
- HTTPS deployment (managed PostgreSQL + GPU/CPU cloud backend) with object storage (S3/R2) for uploaded images.
- Privacy policy, terms, Play Store Data Safety form, and Play Store Internal Testing track.

## Phase 2 — Production Hardening & Local Calibration
- Structured logging, error tracking, metrics/monitoring, rate limiting, and automated DB backups.
- CI/CD automated testing and deployment pipelines.
- GPU inference cost optimization (quantization, batching, or 2D-only fast tier if ablation supports it).
- Collect local cattle photographs paired with real weighing-scale weights and retrain/calibrate for local breeds and stickers.

## Phase 3 — Commercialization
- Subscriptions via Google Play Billing / RevenueCat.
- Server-side entitlement verification and usage quotas.

## Before Going Commercial (Mandatory Checklist)
- [ ] **Ultralytics AGPL-3.0 licence:** Review AGPL-3.0 obligations (or purchase an Ultralytics commercial licence / replace YOLO with an Apache-2.0/MIT model) before distributing a commercial or closed-source backend/app.
- [ ] **Depth Pro weight licence:** Verify Apple's `DepthPro` model/weight licence terms (research vs. commercial use) and remove or replace if commercial redistribution/hosting is restricted.
- [ ] **Dataset licence & attribution:** Verify Acme AI Ltd. dataset (`CC BY 4.0`) and CattleSegment (`CC BY 4.0`) attribution/commercial terms if trained weights derive from them.
- [ ] **Local cattle validation:** Validate MAE/MAPE on real local cattle breeds using physical weighing scales and standardized sticker sizes.
