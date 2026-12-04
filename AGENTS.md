# AGENTS.md — Cattle Weight Project Instructions

## 1. Project Context
- **Goal:** Estimate cattle weight (kg) from a single side-view photo containing a circular reference sticker.
- **Pipeline:** Sticker detection & scaling (DIP) → YOLOv8-seg → Pose keypoints → Depth Pro + point cloud (DIP) → Shape features (DIP) → NMI filtering → LASSO regression → FastAPI backend → Flutter app (`CattleWeight`, `com.talal.cattleweight`).
- **Specification:** `docs/Cattle_Weight_Project_Guide.md` (figures in `docs/figures/`). Read relevant sections before implementing any stage.
- **GitHub:** Private `cattle-weight` repository under Talal's GitHub account.

## 2. Overrides (Supersede the Guide)
- **Timeline:** 7 days full-time (not 3 weeks).
- **Database:** PostgreSQL 16 in Docker Compose with SQLModel (`SQLModel.metadata.create_all` in Phase 0; Alembic in Phase 1). Tables:
  - `animals`: `id`, `tag`, `breed` (nullable), `created_at`
  - `measurements`: `id`, `animal_id`, `image_path`, `predicted_kg`, `actual_kg` (nullable), `sticker_cm`, `model_version`, `created_at`
- **API:** Versioned under `/api/v1` (`/health`, `/predict`, `/animals`).
- **Auth:** None in university MVP (Phase 1).
- **Pose model:** YOLOv8-pose recommended; confirm once with user vs. MMPose when reaching the pose task.
- **Depth Pro:** Included, but first item to cut if behind schedule (report as future work).
- **Paper 2:** Not used anywhere.
- **Training compute:** Kaggle notebooks only (dataset attached there; never download the ~48 GB dataset locally).
- **Predict endpoint:** Stub first (returns fake weight in final response format) so Flutter can be built while models train; swap in real pipeline later without changing schema.
- **Uploads & Secrets:** Uploaded images stored in a persistent Docker volume; secrets, datasets, weights (`*.pt`, `*.pkl`, `*.npy`), and `.env` are never committed.

## 3. Working Modes
- **GUIDED (default for Flutter, DIP features, FastAPI routes):** Explain 1–3 lines → give exact command(s) and folder → include **Google these:** keywords → state expected output → wait for user → verify with read-only checks. One step at a time; give hints first for learning code unless user says `ship it`.
- **AUTO (`auto` / `auto: <task>`):** Print each command and a one-line reason before running, then verify and summarize. Always ask before destructive or hard-to-undo commands (`rm -rf`, `git reset --hard`, force-push, deleting branches, dropping DBs, `docker compose down -v`, global/sudo installs).
- **Both modes:** Small, reviewable changes; Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `ci:`); keep explanations short; ask rather than guessing on ambiguities.

## 4. Session Protocol
- **Start of every session:** Read `AGENTS.md`, `docs/PROGRESS.md`, `docs/DECISIONS.md`; run `git status` and `git log --oneline -10`; summarize state in 3–5 lines and propose the next step. If uncommitted changes exist, compare with `PROGRESS.md`, summarize, and ask whether to continue, commit, or stash.
- **After every completed step:** Update the `In progress / exact next step` line in `docs/PROGRESS.md` and commit (`wip:` or step commit).
- **On `"handoff"`:** Full update of `docs/PROGRESS.md` and `docs/DECISIONS.md`, commit `chore(progress): handoff`, and give the push command.

## 5. Coding Standards
- Python 3.11+, type hints, small single-purpose functions, concise docstrings for non-obvious logic.
- **Single source of truth for DIP/ML code:** All pipeline code lives in `backend/src/cattle_weight/pipeline/`. Kaggle notebooks clone the private repo (using a GitHub token stored in **Kaggle Secrets**, never pasted in code) and run `pip install -e backend/` so training and serving use identical code.
- **Kaggle discipline:** Save checkpoints and artifacts to `/kaggle/working/` so runs are resumable; always test notebooks on a tiny subset (a few images, 1–2 epochs) before full runs.
- **Tests:** Every new module gets at least one test. All DIP shape feature functions must be unit-tested on synthetic shapes (e.g., circle, rectangle) with known analytical answers.
- **Simplicity:** Configuration via environment variables (`pydantic-settings`). No auth, payments, queues, or cloud services in Phase 0.
