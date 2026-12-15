# Progress
Last updated: 2026-12-16 04:33 PKT
Current phase / day: Cloud Live (Neon + Modal + Vercel + Standalone Android APK — Next: GitHub Portfolio Polish, Modal T4 GPU / Async Jobs, Play Store & Kaggle)

## Done
- **Cloud Deployment & Standalone Release APK:**
  - **Database (Neon):** Linked Neon project `round-haze-08505793` (`production` branch); updated `backend/src/cattle_weight/api/db.py` to normalize `postgresql://` / `postgres://` → `postgresql+psycopg://` automatically.
  - **Backend API (Modal):** Deployed `deploy/modal_app.py` (`https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run`, 8 vCPU / 16 GB RAM CPU, `scaledown_window=120`, persistent `kilomoo-uploads` and `kilomoo-hf-cache` volumes) and verified `200 OK` + `real_models` + live mobile predictions.
  - **Web App (Vercel):** Built `flutter build web --release` with live Modal URL and deployed to `https://kilomoo.vercel.app`.
  - **Android Release APK:** Built standalone `app/build/app/outputs/flutter-apk/app-release.apk` (`53.6 MB`) pointed at the live Modal backend.
- **Mobile Live Run & Responsive UI Polish:**
  - Wired `--dart-define=API_BASE_URL` in `app/lib/state/app_state.dart` and `kotlin.incremental=false` in `app/android/gradle.properties`; verified live on `SM A266B` over USB & Wireless Debugging.
  - Updated `AdaptiveNavigationShell` in `app/lib/main.dart` with `LayoutBuilder` breakpoints (`< 600` bottom nav, `600–1200` rail, `> 1200` sidebar), `SafeArea`, `ConstrainedBox(maxWidth: 1200)`, smooth theme animation, and `BouncingScrollPhysics`.
  - Fixed `BentoTile` mobile trailing stacking, `HigStatCard` icon spacing & `FittedBox` value scaling, `CaptureScreen` `_ResponsiveActionButtons` stacking, `SettingsScreen` mobile padding & `FittedBox` theme segments, and `AboutScreen` sticky `Sections` ribbon auto-scroll.
- **All 7 Kaggle Training & Evaluation Notebooks (`00` → `06`) Completed!**
  - `00-data-split`: 4,548 B3/B4 side-view images matched & grouped 70/15/15 split
  - `01-sticker`: Ground-truth sticker radii + DIP validation (`scales.csv`)
  - `02-yolo-seg`: Fine-tuned `yolov8s-seg` (`seg_best.pt`, `seg_eval.csv`)
  - `03-pose`: Fine-tuned `yolov8s-pose` (`pose_best.pt`)
  - `04-depth-pointcloud`: Masked Apple Depth Pro 3D point clouds (`pointclouds.zip`)
  - `05-features`: Full 102-feature extraction (`features_pred.csv`, `features_gt.csv`)
  - `06-regression`: NMI filtering + all 5 report experiments + `regression_bundle.joblib`
- **Backend & DIP/ML Pipeline:** 36/36 `pytest` tests + `ruff` clean; includes **Smart Model Memory Management** (`on_demand` stage-by-stage lazy load + automatic `gc.collect()`/OS heap trim offload vs. `keep_loaded` resident mode, `GET/PUT /api/v1/system/memory`, `POST /api/v1/system/memory/offload`, and clean `lifespan` shutdown teardown), multi-tier HSV saturation ladder (`S >= 80 / 52 / 28` so vivid `20 cm` field stickers under night camera flash snap to their true rim without bleeding into flash-lit fur), lazy COCO `yolov8s-seg` (`cow` class 19) fallback for out-of-domain speckled/spotted coats, `users` table, bcrypt + JWT Auth (`/auth/register`, `/login`, `/me`), per-user animal/measurement isolation, 2-step sticker preview (`POST /api/v1/predict/sticker-preview`), verified prediction, actual-weight `PATCH`, and CORS.
- **Unified Apple HIG Flutter App (`app/` — Laptop Web + Android Mobile):** Light/Dark Apple HIG theme (no green), `AppLogo`, Auth screen, Herd Overview + Animal Detail history, 2-step Weigh flow (`"Calculating dimensions..."` -> green sticker ring & zoomed lock approval -> Weight Result with `AI Overlay | Original` toggle & latency breakdown), persisted saved custom sticker sizes & session-level reapplication, updated **Reference Sticker & Photo Guide** + **Before You Snap** upload checklist (open shade, no night flash shadows, matte non-reflective yellow disc on rigid backing, no other cattle in background, plain contrasting wall), Settings (including **AI Model Memory Management** toggle, live Backend RAM telemetry & manual `Free Model RAM` button), and `scripts/setup_local.ps1` / `.sh`.

## In progress / Upcoming Must-Do Tasks (Queued — Do When Requested)
1. **Modal T4 GPU & Async Prediction Jobs (Future Improvement):** Add a payment method on Modal to unlock `gpu="T4"` in `deploy/modal_app.py` (~2–4s inference instead of CPU), and optionally add async job polling (`POST /predict` → `job_id`) so minimizing the Android app mid-prediction doesn't drop the request.
2. **Optimize GitHub Repository for Public / Portfolio Viewing:** Polish root `README.md` with KiloMoo branding (matching the About section's depth, written naturally with zero AI phrasing), badges, demo screenshots, architecture diagram, and clean repo metadata/topics.
3. **Play Store Prep:** Remove the About section for the Play Store build, disable Vercel Deployment Protection if public web access is desired, and build `flutter build appbundle --release`.
4. **Optimize & Publish Properly on Kaggle:** Clean, document, and structure the Kaggle notebooks / model weights / inference showcase with reproducible execution and `CC BY 4.0` dataset attribution (keep GitHub & Kaggle synced on future changes).
5. **Research Paper & Dataset Publication (Later):** Collect 15–30+ real farm cattle photos with scale weights, draft the LaTeX paper, and consider publishing the dataset.

## Blockers / open questions
- Verifying `07_demo_test.ipynb` (20+ unseen cows) and `08_custom_image_test.ipynb` (user's own cow with red `+` crosshair inside yellow sticker); next download `seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib` into `models/`

## Notes for the next session
- **Play Store Deployment Checkpoint:** Update/redesign (or remove) the **About** section before Play Store deployment.
- **Publishing Roadmap:** (1) Polish GitHub (matching the About section's depth, written naturally with zero AI phrasing), (2) Remove About section for Play Store, (3) Publish on Kaggle (keep GitHub & Kaggle synced on future changes), (4) Consider publishing the dataset later.
- **Always-Available Cloud Deployment Target:** Deployed backend to **Modal** (`deploy/modal_app.py`, `https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run`, 8 vCPU / 16 GB RAM CPU, `scaledown_window=120`) connected to **Neon** (`round-haze-08505793`), and Flutter Web frontend to **Vercel** (`https://kilomoo.vercel.app`). **Future Improvement:** Add a payment method on Modal to unlock `gpu="T4"` in `deploy/modal_app.py` (~2–4s inference instead of CPU, covered by Modal's \$30/mo free credits).
- **UI Design Prompt Reference (`docs/UI_DESIGN_PROMPT.md`):** Whenever any UI/UX design refinement is made, keep `docs/UI_DESIGN_PROMPT.md` updated in sync as Talal's reusable master frontend prompt reference.
- **FINALIZATION — Clean University Submission Package:** Keep all internal engineering/memory docs (`AGENTS.md`, `docs/PROGRESS.md`, `docs/DECISIONS.md`, `docs/REPORT_VIVA_NOTES.md`, etc.) safely in the GitHub repo so nothing is ever lost if deleted locally, **but** at finalization generate a clean university submission folder/script that excludes internal working notes from the submitted project archive.
- **PENDING - Sticker-making User Guide:** Add a user guide (`docs/STICKER_GUIDE.md` + in-app help screen + report appendix) on how to make the reference sticker. **Wait for Talal to dictate the process and final size** (current plan: 10 cm diameter, dark yellow, red `+` crosshair). Do not write it before he provides details. Guide MUST include: use a **stiff/rigid backing** (e.g. card/plastic/foam board) so the sticker does not bend or warp around the cow's curved flank (bending turns the circle into a squashed ellipse and shrinks the visible area -> wrong scale -> wrong weight).
- **Order of work:** Talal runs `08_custom_image_test.ipynb` on his own cattle -> if results look correct -> then real-cow calibration (ask him first).
- **FINALIZATION REQUIREMENT — fully local setup:** Everything runs locally once the app is built (no cloud). Before the report, provide a one-click install script (`scripts/setup_local.ps1` for Windows + `scripts/setup_local.sh`) that creates the venv, installs backend + ML deps, checks/places the downloaded model files (`seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib`) in `models/`, pre-downloads Depth Pro, starts Docker (Postgres + backend), and runs the Flutter app against the local backend. Document it in README + report appendix. Talal will download the model files from Kaggle into `models/`.
- **Field sticker spec (Talal's choice):** dark/golden yellow circle, **min 10 cm diameter, red `+` crosshair**. Detector tuned + unit-tested for this (shade-tolerant dark-yellow HSV range + crosshair bridging). Physical-size calibration still pending on a real cow (see below).
- **PENDING — ASK TALAL ABOUT REAL-COW CALIBRATION** (after model testing & app are working): training sticker 4.4 cm is unverified (displayed cm ~3–4× too small). Talal can test on a real cow: needs sticker diameter, tape measurements, and ideally scale weight. See `docs/ROADMAP.md` Phase 0.
- **Mandatory App UX Requirement:** When building/updating the Flutter app & FastAPI endpoints, Step 1 MUST show a loader saying **`"Calculating dimensions..."`**, display the **sticker-detected preview image**, and ask the user to **approve the yellow sticker detection** before running final weight prediction!
- Set `INSTALL_ML=true` in `.env` before `docker compose up --build -d` once `.pt` and `.joblib` files are placed in `models/`.
