# Progress
Last updated: 2026-12-22 13:45 PKT
Current phase / day: University MVP Submitted + T4 GPU Cloud Stack Live (Vercel + Modal T4 GPU + Neon + Standalone Android APK — Next: Model Retraining / Calibration, GitHub Portfolio Polish, Kaggle Publication & Play Store)

## Done
- **Unified Weigh Cattle Queue Workspace, Full Priority Preemption & Anti-AI-Cliché UI Polish:**
  - **Unified Weigh Workspace (`CaptureScreen`):** Eliminated the split "top stage + buried bottom queue" layout. Now features a compact top intake bar (`Choose Photos` · `Camera` · `Sample Cows` bottom sheet · `Photo Tips` bottom sheet + `4.4 cm · Sample` / `20.0 cm · Field` default picker) and **one single unified queue** immediately below (`inlineAccordion` on `< 920px` so sticker confirmation, preview, and weight results expand directly inside each animal's queue row; master-detail `5:7` split with queue on the left on `>= 920px`).
  - **Complete Queue Reordering & Preemption (`AppState` + `CaptureScreen`):** `orderedWeighQueue` aligns visual order with execution order; added `↑` (`moveQueueItemUp`), `↓` (`moveQueueItemDown`), `Move to #1 Next` (`prioritizeQueueItemNext`), and **`⚡ Now` (`preemptAndWeighNow`)** to pause an in-flight slow calculation back to `#1 Next` and immediately weigh an urgent waiting animal, plus `Confirm All` and `Retry Failed` batch controls.
  - **Card Headers, Segmented Toggle & Editorial Tabs:** 2-line responsive `HigStatCard` headers + `2 + 1` mobile layout on 3-card strips (`ResultScreen`, `AnimalDetailScreen`); `AI Overlay` | `Original Photo` `FittedBox` toggle on `ResultScreen`; replaced `01` pill buttons, `02 //` headings, and glowing-dot hero pills (`LandingScreen`, `AboutScreen`) with editorial underline tabs and plain eyebrows; added `Recent Weighings` list on `HomeScreen` and `RefreshIndicator` on `AnimalDetailScreen`.
- **Cloud Deployment & Standalone Release APK (All Live):**
  - **Database (Neon):** Linked Neon project `round-haze-08505793` (`production` branch); updated `backend/src/cattle_weight/api/db.py` to normalize `postgresql://` / `postgres://` → `postgresql+psycopg://` automatically.
  - **Backend API (Modal T4 GPU):** Deployed `deploy/modal_app.py` (`https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run`, **NVIDIA T4 GPU (`float16` Depth Pro + CUDA YOLOv8)**, 8 GB RAM, `scaledown_window=120`, persistent `kilomoo-uploads` and `kilomoo-hf-cache` volumes, \$0 spend cap over free \$30/mo credits) and verified `200 OK` (~2 s cold start) + `real_models`.
  - **Web App (Vercel):** Built `flutter build web --release` with live Modal URL and deployed to `https://kilomoo.vercel.app`.
  - **Android Release APK:** Built standalone `app/build/app/outputs/flutter-apk/app-release.apk` (`53.9 MB`) pointed at the live Modal backend.
- **Mobile Live Run & Responsive Shell:**
  - Wired `--dart-define=API_BASE_URL` in `app/lib/state/app_state.dart` and `kotlin.incremental=false` in `app/android/gradle.properties`; verified live on `SM A266B` over USB & Wireless Debugging.
  - Updated `AdaptiveNavigationShell` in `app/lib/main.dart` with `LayoutBuilder` breakpoints (`< 600` bottom nav, `600–1200` rail, `> 1200` sidebar), `SafeArea`, `ConstrainedBox(maxWidth: 1200)`, smooth theme animation, and `BouncingScrollPhysics`.
- **All 7 Kaggle Training & Evaluation Notebooks (`00` → `06`) + Model Weights (`models/`) + University Submission Completed:**
  - `00-data-split` (4,548 B3/B4 frames, 70/15/15 animal-grouped split), `01-sticker` (`scales.csv`), `02-yolo-seg` (`seg_best.pt`), `03-pose` (`pose_best.pt`), `04-depth-pointcloud` (`pointclouds.zip`), `05-features` (102 features), `06-regression` (NMI + 5 ablation experiments + `regression_bundle.joblib`).
  - University project ZIP submitted.
- **Backend & DIP/ML Pipeline:** 38/38 `pytest` tests + `ruff` clean; Smart Model Memory Management (`on_demand` vs `keep_loaded`), cooperative prediction cancellation (`POST /api/v1/predict/cancel/{request_id}`), multi-tier HSV saturation ladder (`S >= 80 / 52 / 28`), lazy COCO `yolov8s-seg` (`cow` class 19) spotted-coat fallback, `users` table + bcrypt/JWT auth, per-user isolation, 2-step sticker preview + verified prediction, actual-weight `PATCH`, and local setup scripts (`scripts/setup_local.ps1` / `.sh`, `scripts/start_demo.ps1`).

## Next Steps / Queued Roadmap (Do in This Order When Requested)
1. **Polish GitHub Repository for Public / Portfolio Viewing:**
   - Rewrite root `README.md` with KiloMoo branding, matching the `About` section's technical clarity and depth, **written in a natural human-authored engineering tone (zero AI phrasing/clichés)**, with architecture diagram, screenshots, live links, and local/cloud quickstart.
   - Disable Vercel Deployment Protection (`vercel_authentication`) in Vercel Project Settings if public unauthenticated access to `https://kilomoo.vercel.app` is desired, and optionally attach `app-release.apk` to a GitHub Release (`v0.2.0`).
2. **Optimize & Publish Properly on Kaggle:**
   - Clean, document, and publish the Kaggle notebooks (`00`–`06`) + trained weights / inference showcase in a natural human-authored style with reproducible steps and `CC BY 4.0` dataset attribution (**keep GitHub & Kaggle synced whenever future changes are made**).
3. **Async Mobile Backgrounding, Manual Sticker Adjustment & Model Upgrades (Pre-Play-Store):**
   - **Interactive Manual Sticker Adjustment by Hand:** Let the user drag/resize the green circle by hand on the Confirm Sticker step whenever auto-detection is slightly off (sending adjusted `verified_center_x`, `verified_center_y`, `verified_radius_px`, which `/api/v1/predict` already accepts).
   - Retrain `06_regression` with volumetric interaction features, ensemble/log-space regression, combined `B3+B4` production split, and prediction confidence intervals (`± X kg`), plus coat-invariant `YOLOv8` retraining.
   - Add async background prediction jobs (`POST /api/v1/predict/async` → `job_id` + status polling / DB auto-save) so minimizing or closing the mobile app mid-prediction never drops an in-flight job.
4. **Play Store Release Prep:**
   - Remove (or replace) the academic **About** monograph section for the consumer Play Store build.
   - Finalize sticker-making user guide (`docs/STICKER_GUIDE.md`) if needed, configure release signing key + Privacy Policy / Data Safety, and build `flutter build appbundle --release`.
5. **Real-Cow Field Validation, Research Paper & Dataset Publication (Later):**
   - Collect 15–30+ real local farm cattle photos using the rigid matte yellow field sticker paired with tape measurements and physical scale weights (also solves exact `training_sticker_cm` calibration).
   - Draft research paper in LaTeX (highlighting multi-tier flash/shade HSV + crosshair bridging, spotted-coat fallback, human-in-the-loop cubic-error mitigation, and 2D+3D ablations) and consider publishing the curated local dataset.

## Blockers / open questions
- None — all local tests (`38/38 pytest`, `ruff`, `flutter analyze`) and cloud deployments (Neon + Modal + Vercel + Release APK) are live and passing.

## Standing Rules & Notes for Future Sessions
- **Human-Authored Tone Rule:** All public-facing docs, GitHub `README.md`, Kaggle notebooks, and UI copy must read naturally as human-written engineering work — zero robotic numbering (`01 //`), glowing-dot hero pills, or AI buzzwords.
- **Keep GitHub & Kaggle Synced:** Whenever pipeline, model, or benchmark changes are made in the future, update both GitHub and Kaggle together.
- **Play Store Checkpoint:** Remove/redesign the academic `About` section before Play Store submission.
- **UI Design Prompt Reference (`docs/UI_DESIGN_PROMPT.md`):** Keep `docs/UI_DESIGN_PROMPT.md` updated in sync whenever UI/UX patterns evolve.
- **Live Cloud Stack Reference:**
  - **Web App (Vercel):** `https://kilomoo.vercel.app` (deploy via `npx --yes vercel deploy app/build/web --prod --yes`)
  - **Backend API (Modal):** `https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run` (deploy via `backend\.venv\Scripts\modal.exe deploy deploy/modal_app.py`; secret `kilomoo-secrets`; volumes `kilomoo-uploads`, `kilomoo-hf-cache`)
  - **Database (Neon):** Project `round-haze-08505793` (`org-late-snow-74663537`, branch `production`)
  - **Standalone Android APK:** `app/build/app/outputs/flutter-apk/app-release.apk` (build via `flutter build apk --release --dart-define=API_BASE_URL=https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run`)
- **Mandatory App UX Requirement:** Step 1 shows `"Calculating dimensions..."`, displays the sticker-detected preview image + zoomed lock, and asks the user to confirm the yellow sticker before running 3D weight estimation.
