# Progress
Last updated: 2026-12-24 06:30 PKT
Current phase / day: Step 1 Completed & Deployed (Herd Management & Weight Tracking Live on Modal T4 + Neon + Vercel) — Next: Step 2 (Two-Tier Layman + Hosted Technical About)

## Done
- **Step 1 — Herd Management & Animal Weight Tracking ("My Herd" Optimization — Live):**
  - **Database & API (`models.py`, `db.py`, `schemas.py`, `routes.py`):** Expanded `animals` (`category`, `status`, `target_weight_kg`, `notes`) and `measurements` (`notes`, `is_manual`) with automatic idempotent SQLite/PostgreSQL startup column upgrades (`_upgrade_legacy_columns`). Added automatic roll-up tracking metrics (`starting_weight_kg`, `previous_weight_kg`, `total_gain_kg`, `recent_change_kg`, `avg_daily_gain_kg` with $\ge 1$-day guard, `days_since_weighed`, `estimated_days_to_target`), plus `PATCH`/`DELETE /animals/{id}`, `POST /animals/{id}/measurements` (manual scale/purchase logs with optional date), `PATCH`/`DELETE /measurements/{id}` (Quick-Weigh ear-tag linking & notes), and `GET /measurements/{id}/image`. Verified `40/40 pytest` + `ruff` clean.
  - **My Herd Dashboard (`home_screen.dart` & `app_state.dart`):** Replaced the misleading cross-cow chart with an **Animal Growth Spotlight Chart** (with quick animal switcher pills, target reference line, and scale checkup rings), 4 actionable herd cards (`Active Herd` + total weight, `Average Weight`, `Tracked Herd Gain` + mean ADG, `Needs Weigh-In` 14-day alert), filter chips (`Active`, `Needs Weigh-In`, `Target Met`, `Sold / Archived`, `All`), sorting (`Recent`, `Heaviest`, `Highest Gain`, `Tag A–Z`), 1-tap `Link Tag` on unlinked Quick Weighs, and 1-click **Export CSV** herd report.
  - **Animal Profile & Timeline (`animal_detail_screen.dart`):** Added full Add/Edit/Delete profile dialog, manual scale weight logging with date picker, 4 performance cards (`Current Weight`, `Total Gain`, `Daily Gain ADG`, `Target Weight`), target progress bar with remaining days estimate, per-weighing step-delta chips, saved photo viewer, and record management bottom sheet.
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

## Next Steps / Master Roadmap (Execute in This Exact Order When Requested)
1. ~~**Herd Management & Animal Weight Tracking ("My Herd" Optimization):**~~ *(Completed & Deployed)*
2. **Simplified Layman In-App "About" + Hosted Technical Monograph (Exact Next Step):**
   - Replace the in-app **About** section with a **clean, layman-friendly About** focused on what KiloMoo does, *why* contactless photo weighing is needed on farms/markets, and practical everyday benefits for farmers and traders.
   - **Preserve the full detailed technical About monograph:** keep it in the GitHub repo and **deployed online** (e.g., dedicated route/hosted page on Vercel or GitHub Pages), accessible via links on **GitHub** and **Kaggle**, plus a **small subtle button inside the simplified in-app About** (*"Technical & Research Details"*) leading to the deployed monograph.
3. **Optional Manual Sticker Correction by Hand + Bent-Sticker Directions, Self-Hosted Modal Option & App Polish:**
   - Keep automatic sticker detection as the default, and add an **optional manual circle adjustment** tool on the Confirm Sticker step (drag center + resize radius, passing `verified_center_x`, `verified_center_y`, `verified_radius_px` to `/api/v1/predict`).
   - Add clear user guidance for **bent or angled stickers**: instruct the user that **if the sticker is curved/bent on the cow's body, adjust the circle so the sticker's edge touches the circle at a minimum of two opposite points** (preserving the true un-foreshortened physical diameter).
   - **Bring Your Own Free Cloud Server (Self-Hosted Modal Script + AI Deploy Prompt):** Ship a 1-command deploy script (`scripts/deploy_modal.ps1` / `.sh`) + copy-paste AI agent prompt (`docs/DEPLOY_PROMPT.md`) that sets up a user's own free Modal T4 GPU backend (with single-account persistent-volume SQLite default or optional Neon Postgres, auto-downloaded release weights, and QR/deep-link server pairing in KiloMoo) so users can run KiloMoo free forever on their own \$30/mo Modal quota without burning the author's credits.
   - Polish remaining app details (including async background job polling so minimizing the mobile app never drops an active weighing, and redeploying Web + APK).
4. **Dataset Preparation, Model Fine-Tuning & Recording Results:**
   - Once the prepared/expanded dataset is ready, fine-tune the pipeline models (`YOLOv8-seg`, `YOLOv8-pose`, real-cow sticker calibration, and upgraded `06_regression` features/ensembles) and systematically record all validation/test metrics and ablation results.
5. **Sync & Push to Kaggle and GitHub:**
   - Update and publish the polished **GitHub** repository (`README.md`, architecture, results, link to deployed technical About, Release APK) and **Kaggle** notebooks/weights (`00`–`06`, `CC BY 4.0` attribution, link to deployed technical About) — written in a **100% natural human-authored tone (zero AI clichés)** and kept strictly in sync whenever future changes happen.
6. **Research Paper, Dataset Publication & Play Store Release:**
   - Prepare and submit the research paper (and evaluate publishing the curated dataset), plus finalize Play Store release packaging (`flutter build appbundle --release`).

## Blockers / open questions
- None — all local tests (`38/38 pytest`, `ruff`, `flutter analyze`) and cloud deployments (Neon + Modal + Vercel + Release APK) are live and passing.

## Standing Rules & Notes for Future Sessions
- **Human-Authored Tone Rule:** All public-facing docs, GitHub `README.md`, Kaggle notebooks, and UI copy must read naturally as human-written engineering work — zero robotic numbering (`01 //`), glowing-dot hero pills, or AI buzzwords.
- **Two-Tier About Rule:** In-app `About` becomes simple & layman-focused (why we need it + practical benefits) with a small button linking to the **hosted full technical About**, which also stays deployed and linked from GitHub and Kaggle.
- **Manual Sticker Bent-Surface Rule:** Manual sticker ring correction is **optional**; directions must explicitly guide the user that if a sticker is bent/curved, they should size/align the circle so the sticker touches the circle at **minimum two opposite points**.
- **Keep GitHub & Kaggle Synced:** Whenever pipeline, model, or benchmark changes are made in the future, update both GitHub and Kaggle together.
- **UI Design Prompt Reference (`docs/UI_DESIGN_PROMPT.md`):** Keep `docs/UI_DESIGN_PROMPT.md` updated in sync whenever UI/UX patterns evolve.
- **Live Cloud Stack Reference:**
  - **Web App (Vercel):** `https://kilomoo.vercel.app` (deploy via `npx --yes vercel deploy app/build/web --prod --yes`)
  - **Backend API (Modal):** `https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run` (deploy via `backend\.venv\Scripts\modal.exe deploy deploy/modal_app.py`; secret `kilomoo-secrets`; volumes `kilomoo-uploads`, `kilomoo-hf-cache`)
  - **Database (Neon):** Project `round-haze-08505793` (`org-late-snow-74663537`, branch `production`)
  - **Standalone Android APK:** `app/build/app/outputs/flutter-apk/app-release.apk` (build via `flutter build apk --release --dart-define=API_BASE_URL=https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run`)
- **Mandatory App UX Requirement:** Step 1 shows `"Calculating dimensions..."`, displays the sticker-detected preview image + zoomed lock (with optional hand adjustment), and asks the user to confirm the yellow sticker before running 3D weight estimation.
