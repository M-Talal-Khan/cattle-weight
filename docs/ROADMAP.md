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

## Phase 1B — Public Portfolio, Kaggle & Play Store Release (Next)
- [ ] **GitHub Portfolio Polish:** Rewrite root `README.md` to match the `About` section's depth in a natural human-authored tone (zero AI phrasing), add screenshots/diagrams, disable Vercel Deployment Protection if public access is desired, and publish a GitHub Release with `KiloMoo.apk`.
- [ ] **Kaggle Publication:** Clean and publish notebooks `00`–`06` + model weights + inference showcase with `CC BY 4.0` dataset attribution (keep GitHub & Kaggle synced on future changes).
- [ ] **Manual Sticker Adjustment by Hand:** Allow dragging and resizing the green sticker circle directly on the Confirm Sticker preview (passing user-adjusted `verified_center_x`, `verified_center_y`, `verified_radius_px` to `/api/v1/predict`) so 100% of field photos can be calibrated even under harsh glare or partial occlusion.
- [ ] **Async Background Jobs:** Add async job polling (`job_id`) so closing/minimizing the Android app mid-prediction never drops a job.
- [ ] **Play Store Build:** Remove the academic `About` monograph section for the Play Store build, add Privacy Policy & Data Safety metadata, and build signed `flutter build appbundle --release`.

## Phase 2 — Real-Cow Field Calibration, Research Paper & Dataset
- [ ] **Real-cow sticker calibration & field validation:** Collect 15–30+ local cattle photos using the rigid matte yellow field sticker (`20 cm` or custom diameter with red `+` crosshair) paired with tape measurements and physical scale weights to calibrate `training_sticker_cm` and report real-farm MAE / MAPE / $R^2$.
- [ ] **Research Paper & Dataset:** Draft conference/journal manuscript in LaTeX (multi-tier HSV + crosshair bridging, spotted-coat fallback, human-in-the-loop cubic-scale verification, 2D+3D ablations) and evaluate publishing the local cattle dataset.

## Phase 3 — Commercialization
- Subscriptions via Google Play Billing / RevenueCat.
- Server-side entitlement verification and usage quotas.

## Before Going Commercial (Mandatory Checklist)
- [ ] **Ultralytics AGPL-3.0 licence:** Review AGPL-3.0 obligations (or purchase an Ultralytics commercial licence / replace YOLO with an Apache-2.0/MIT model) before distributing a commercial or closed-source backend/app.
- [ ] **Depth Pro weight licence:** Verify Apple's `DepthPro` model/weight licence terms (research vs. commercial use) and remove or replace if commercial redistribution/hosting is restricted.
- [ ] **Dataset licence & attribution:** Verify Acme AI Ltd. dataset (`CC BY 4.0`) and CattleSegment (`CC BY 4.0`) attribution/commercial terms if trained weights derive from them.
- [ ] **Local cattle validation:** Validate MAE/MAPE on real local cattle breeds using physical weighing scales and standardized sticker sizes.
