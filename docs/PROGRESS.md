# Progress
Last updated: 2026-12-08 19:10 PKT
Current phase / day: Phase 1 Complete (KiloMoo Web & Backend Verified + Real Field Cattle Flash/Spotted-Coat Sticker & Segmentation Fix — Next: Mobile Live Run, Project Report, Public GitHub Showcase Optimization, Kaggle Publication & Final UI Touches)

## Done
- **All 7 Kaggle Training & Evaluation Notebooks (`00` → `06`) Completed!**
  - `00-data-split`: 4,548 B3/B4 side-view images matched & grouped 70/15/15 split
  - `01-sticker`: Ground-truth sticker radii + DIP validation (`scales.csv`)
  - `02-yolo-seg`: Fine-tuned `yolov8s-seg` (`seg_best.pt`, `seg_eval.csv`)
  - `03-pose`: Fine-tuned `yolov8s-pose` (`pose_best.pt`)
  - `04-depth-pointcloud`: Masked Apple Depth Pro 3D point clouds (`pointclouds.zip`)
  - `05-features`: Full 102-feature extraction (`features_pred.csv`, `features_gt.csv`)
  - `06-regression`: NMI filtering + all 5 report experiments + `regression_bundle.joblib`
- **Backend & DIP/ML Pipeline:** 34/34 `pytest` tests + `ruff` clean; includes multi-tier HSV saturation ladder (`S >= 80 / 52 / 28` so vivid `20 cm` field stickers under night camera flash snap to their true rim without bleeding into flash-lit fur, with `0.00%` drift across dataset stickers), lazy COCO `yolov8s-seg` (`cow` class 19) fallback for out-of-domain speckled/spotted coats (e.g., Cholistani cattle), `users` table, bcrypt + JWT Auth (`/auth/register`, `/login`, `/me`), per-user animal/measurement isolation, 2-step sticker preview (`POST /api/v1/predict/sticker-preview`), verified prediction, actual-weight `PATCH`, and CORS.
- **Unified Apple HIG Flutter App (`app/` — Laptop Web + Android Mobile):** Light/Dark Apple HIG theme (no green), `AppLogo` placeholder (`app/lib/widgets/app_logo.dart`), Auth screen, Herd Overview + Animal Detail history, 2-step Weigh flow (`"Calculating dimensions..."` -> green sticker ring & zoomed lock approval -> Weight Result with `AI Overlay | Original` toggle & latency breakdown), Sticker Guide, Settings, and `scripts/setup_local.ps1` / `.sh`.

## In progress / Upcoming Must-Do Tasks (Queued — Do When Requested)
1. **Run KiloMoo on Mobile Connected to Laptop AI Models:** Launch and verify the Flutter Android app on a physical phone / emulator over Wi-Fi (`http://<laptop-WiFi-IP>:8000`) while `seg_best.pt`, `pose_best.pt`, `Depth Pro`, and `regression_bundle.joblib` run live on the laptop FastAPI server.
2. **Generate Complete Project Report File:** Write the formal university Digital Image Processing & Computer Vision project report (covering problem formulation, 20 cm reference-sticker geometry, 6-stage DIP/DL pipeline, 102 features, NMI + LASSO experiments & ablations, architecture, and screenshots/figures).
3. **Optimize GitHub Repository for Public / Portfolio Viewing:** Polish root `README.md` with KiloMoo branding, badges, hero demo visuals/screenshots, architecture diagram, clear quickstart, clean repo metadata/topics, and ensure zero internal scratch/clutter leaks when showcasing publicly.
4. **Optimize & Publish Properly on Kaggle:** Clean, document, and structure the Kaggle notebooks / model weights / inference showcase with proper markdown narratives, reproducible execution, and `CC BY 4.0` dataset attribution so it publishes cleanly on Kaggle.
5. **Iterative UI Touches & Refinements:** Apply targeted visual/UX polish across Web & Mobile screens as requested during testing.
6. **Smart Model Memory Management (`On-Demand Load/Offload` vs. `Keep All Loaded`):** Add a selectable memory mode (configurable in App Settings & FastAPI backend) supporting **(a) On-Call Load & Automatic Offload** (`gc.collect()` / cache release after inference or queue idle so Apple Depth Pro + YOLO don't stay pinned in RAM when idle) and **(b) Load All at All Times** (keeps all models resident in RAM for fastest back-to-back batch runs).

## Blockers / open questions
- Verifying `07_demo_test.ipynb` (20+ unseen cows) and `08_custom_image_test.ipynb` (user's own cow with red `+` crosshair inside yellow sticker); next download `seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib` into `models/`

## Notes for the next session
- **UI Design Prompt Reference (`docs/UI_DESIGN_PROMPT.md`):** Whenever any UI/UX design refinement is made, keep `docs/UI_DESIGN_PROMPT.md` updated in sync as Talal's reusable master frontend prompt reference.
- **FINALIZATION — Clean University Submission Package:** Keep all internal engineering/memory docs (`AGENTS.md`, `docs/PROGRESS.md`, `docs/DECISIONS.md`, `docs/REPORT_VIVA_NOTES.md`, etc.) safely in the GitHub repo so nothing is ever lost if deleted locally, **but** at finalization generate a clean university submission folder/script that excludes internal working notes from the submitted project archive.
- **PENDING - Sticker-making User Guide:** Add a user guide (`docs/STICKER_GUIDE.md` + in-app help screen + report appendix) on how to make the reference sticker. **Wait for Talal to dictate the process and final size** (current plan: 10 cm diameter, dark yellow, red `+` crosshair). Do not write it before he provides details. Guide MUST include: use a **stiff/rigid backing** (e.g. card/plastic/foam board) so the sticker does not bend or warp around the cow's curved flank (bending turns the circle into a squashed ellipse and shrinks the visible area -> wrong scale -> wrong weight).
- **Order of work:** Talal runs `08_custom_image_test.ipynb` on his own cattle -> if results look correct -> then real-cow calibration (ask him first).
- **FINALIZATION REQUIREMENT — fully local setup:** Everything runs locally once the app is built (no cloud). Before the report, provide a one-click install script (`scripts/setup_local.ps1` for Windows + `scripts/setup_local.sh`) that creates the venv, installs backend + ML deps, checks/places the downloaded model files (`seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib`) in `models/`, pre-downloads Depth Pro, starts Docker (Postgres + backend), and runs the Flutter app against the local backend. Document it in README + report appendix. Talal will download the model files from Kaggle into `models/`.
- **Field sticker spec (Talal's choice):** dark/golden yellow circle, **min 10 cm diameter, red `+` crosshair**. Detector tuned + unit-tested for this (shade-tolerant dark-yellow HSV range + crosshair bridging). Physical-size calibration still pending on a real cow (see below).
- **PENDING — ASK TALAL ABOUT REAL-COW CALIBRATION** (after model testing & app are working): training sticker 4.4 cm is unverified (displayed cm ~3–4× too small). Talal can test on a real cow: needs sticker diameter, tape measurements, and ideally scale weight. See `docs/ROADMAP.md` Phase 0.
- **Mandatory App UX Requirement:** When building/updating the Flutter app & FastAPI endpoints, Step 1 MUST show a loader saying **`"Calculating dimensions..."`**, display the **sticker-detected preview image**, and ask the user to **approve the yellow sticker detection** before running final weight prediction!
- Set `INSTALL_ML=true` in `.env` before `docker compose up --build -d` once `.pt` and `.joblib` files are placed in `models/`.
