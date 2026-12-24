# Product & Engineering Roadmap

## Phase 0 — University MVP (Completed & Submitted)
- [x] FastAPI + PostgreSQL 16 / SQLite local fallback with `/api/v1/health`, `/api/v1/predict/sticker-preview`, `/api/v1/predict`, `/api/v1/animals`, `/api/v1/measurements`, `/api/v1/system/memory`.
- [x] Shared DIP/ML package (`backend/src/cattle_weight/pipeline/`) unit-tested (`38/38 pytest`, `ruff` clean) and reused across all 7 Kaggle notebooks (`00` → `06`).
- [x] Trained weights (`seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib`) + Depth Pro 3D pipeline + multi-tier HSV sticker ladder + spotted-coat fallback.
- [x] Unified Flutter Web & Android app (`KiloMoo`, `com.talal.cattleweight`) + local setup scripts (`scripts/setup_local.ps1` / `.sh`, `scripts/start_demo.ps1`).
- [x] University project submission archive completed and submitted.

## Phase 1A — Cloud Deployment & Multi-User Foundation (Completed & Live)
- [x] Custom `bcrypt` + JWT Bearer Authentication (`/api/v1/auth/register`, `/login`, `/me`) with per-user `animals` and `measurements` isolation.
- [x] Managed Serverless PostgreSQL on **Neon** (`round-haze-08505793`).
- [x] Serverless ML Backend on **Modal** (`deploy/modal_app.py`, **NVIDIA T4 GPU**, 8 GB RAM, auto-sleep `scaledown_window=120`, persistent volumes).
- [x] Hosted Flutter Web app on **Vercel** (`https://kilomoo.vercel.app`) + standalone Android Release APK (`app-release.apk`).
- [x] Unified inline-accordion Weigh queue with `↑` / `↓` reordering and `⚡ Now` cooperative preemption.

## Phase 1B — Herd Management, Layman UX & Manual Sticker Calibration (Next)
- [x] **Herd Management & Animal Weight Tracking ("My Herd" Optimization):** Added livestock tracking features — weight gain & Average Daily Gain (ADG) trends, optional target weights & animal notes/status/category, search/sort/filter across the herd, manual scale weight logs, Quick-Weigh ear-tag linking, CSV export, editing/managing animal & measurement records, and Animal Growth Spotlight chart.
- [x] **Two-Tier "About" Architecture (Layman In-App + Deployed Technical Monograph):**
  - Replaced the in-app `About` tab with a simple, layman-friendly explanation of what KiloMoo is, why contactless cattle weighing is needed, and its practical benefits for farmers and livestock traders (alongside HCI-validated `+ Log Real Weight` flows across the app).
  - Preserved the full 8-section interactive Technical Monograph deployed at `https://kilomoo.vercel.app/research` (and archived in `docs/TECHNICAL_MONOGRAPH.md`), accessible via a small button inside the simplified `About` and ready for GitHub/Kaggle links.
- [x] **Optional Manual Sticker Correction + Bent-Sticker Directions & Built-In Tape Calculator:** Added optional true-circle hand adjustment on Confirm Sticker + failed-detection rescue (`verified_center_x`, `verified_center_y`, `verified_radius_px`) with visual & text directions (*if the sticker is bent/curved, adjust the true circle so the sticker touches it at a minimum of two opposite points*), plus built-in Schaeffer Chest Tape Measure calculator & anatomical cow guide.
- [x] **Bring Your Own Free Cloud Server (Modal 1-Click Script + AI Deploy Prompt):** Added dual-mode `deploy/modal_app.py` (Neon PostgreSQL or 1-account persistent-volume SQLite with `max_containers=1` and auto-commit middleware), `scripts/deploy_modal.ps1` / `.sh`, `docs/DEPLOY_PROMPT.md`, `?server=` 1-click Web pairing URL parsing in `AppState`, and Settings copy buttons — keeping KiloMoo free at `$0` server cost to the author.
- [x] **App Polish & Async Background Jobs:** Added persistent `prediction_jobs` table + `POST /api/v1/predict/async` (`202`) & `GET /api/v1/predict/jobs/{job_id}` polling with DB auto-save and mobile reconnect tolerance (plus graceful fallback to synchronous `/predict` for older servers).

## Phase 2 — Dataset Fine-Tuning, Kaggle & GitHub Release, and Publication
- [ ] **Dataset Preparation, Fine-Tuning & Benchmark Recording:** Fine-tune segmentation, pose, real-cow sticker calibration, and regression models on the prepared dataset and record all quantitative evaluation metrics & ablations.
- [ ] **GitHub & Kaggle Release (Human-Authored, Synced):** Rewrite root `README.md` and publish cleaned Kaggle notebooks (`00`–`06`) + updated weights (`CC BY 4.0` attribution) in a natural human-authored tone (zero AI phrasing), linking to the deployed technical `About` page and keeping GitHub & Kaggle synced on all future updates.
- [ ] **Research Paper, Dataset Publication & Play Store Build:** Draft and submit the research manuscript, evaluate publishing the curated cattle dataset, and package the signed consumer Play Store build (`flutter build appbundle --release`).

## Phase 3 — Commercialization
- Subscriptions via Google Play Billing / RevenueCat.
- Server-side entitlement verification and usage quotas.

## Before Going Commercial (Mandatory Checklist)
- [ ] **Ultralytics AGPL-3.0 licence:** Review AGPL-3.0 obligations (or purchase an Ultralytics commercial licence / replace YOLO with an Apache-2.0/MIT model) before distributing a commercial or closed-source backend/app.
- [ ] **Depth Pro weight licence:** Verify Apple's `DepthPro` model/weight licence terms (research vs. commercial use) and remove or replace if commercial redistribution/hosting is restricted.
- [ ] **Dataset licence & attribution:** Verify Acme AI Ltd. dataset (`CC BY 4.0`) and CattleSegment (`CC BY 4.0`) attribution/commercial terms if trained weights derive from them.
- [ ] **Local cattle validation:** Validate MAE/MAPE on real local cattle breeds using physical weighing scales and standardized sticker sizes.
