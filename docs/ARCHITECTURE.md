# System & UI Architecture — `KiloMoo` (`CattleWeight`)

## 1. Unified Multi-Platform Overview
- **Single Flutter Codebase (`app/`):** Compiles into **both**:
  - **Web App (`https://kilomoo.vercel.app` / `flutter run -d chrome`):** Adaptive shell (`LayoutBuilder`: `< 600 px` bottom tab bar, `600–1200 px` collapsed icon rail, `> 1200 px` collapsible sidebar; `maxWidth: 1200 px` centered content).
  - **Android Mobile App (`com.talal.cattleweight` / `flutter build apk --release`):** Native phone camera capture + gallery upload, `--dart-define=API_BASE_URL=...` compile-time default plus live runtime override in **Settings → Server URL**.
- **Weigh Cattle Workspace (`CaptureScreen`):**
  - Compact top intake & defaults bar (`Choose Photos` · `Camera` · `Sample Cows` bottom sheet · `Photo Tips` bottom sheet + `4.4 cm · Sample` / `20.0 cm · Field` default sticker picker).
  - **Mobile/Tablet (`< 920 px`):** Single unified inline-accordion queue where sticker confirmation, size switching, ear-tag linking, `↑` / `↓` reordering, `⚡ Now` preemption, and weight results expand directly inside each animal's row.
  - **Desktop (`>= 920 px`):** `5:7` master-detail split with the reorderable queue on the left and the selected animal's inspector on the right.
- **Cross-Platform Media Rule:** All image uploads and previews operate strictly on in-memory `Uint8List` bytes (`XFile.readAsBytes()`, `Image.memory`, `MultipartFile.fromBytes`) — never `dart:io File` — guaranteeing identical behavior on Web and Android.
- **Design System (Apple Human Interface Guidelines — HIG):**
  - **Light Mode:** `#F2F2F7` grouped canvas, `#FFFFFF` inset cards, `1 px` `#E5E5EA` hairline separators, `#007AFF` Apple System Blue primary accent, `#FF9500` amber badge, `#FF3B30` destructive, `#1C1C1E` / `#6E6E73` typography.
  - **Dark Mode:** `#000000` canvas, `#1C1C1E` elevated cards, `#2C2C2E` inputs, `#0A84FF` system blue.
  - **Brand Mark:** Isolated in `app/lib/widgets/app_logo.dart` for one-line replacement with custom logo artwork.

---

## 2. End-to-End 2-Step Verification & Inference Flow

```mermaid
sequenceDiagram
    actor User as User (Laptop Web or Android)
    participant App as Flutter App (Apple HIG)
    participant API as FastAPI (/api/v1)
    participant DB as PostgreSQL 16

    User->>App: Sign In / Create Account
    App->>API: POST /api/v1/auth/login (or /register)
    API->>DB: Verify / store bcrypt password hash
    API-->>App: JWT Bearer Token + User Profile

    User->>App: Upload Photo or Capture with Camera
    App->>App: Show loader: "Calculating dimensions..."
    App->>API: POST /api/v1/predict/sticker-preview (image + sticker_cm)
    API-->>App: Full Preview PNG + Zoomed Sticker PNG + (cx, cy, r_px)

    App->>User: Display Green Circle & Ask Approval
    alt User Approves Sticker
        User->>App: Tap "Approve & Predict Weight"
        App->>App: Show loader: "Estimating cattle weight..."
        App->>API: POST /api/v1/predict (image + verified cx, cy, r_px)
        API->>DB: Save Measurement linked to User & Animal
        API-->>App: Predicted Weight (kg) + 9-Keypoint Overlay + Timing
    else Sticker Wrong / Occluded
        User->>App: Tap "Retake / Choose Another Photo"
    end
```

---

## 3. Database Schema (PostgreSQL 16 + SQLModel)
- **`users`:** `id` (PK), `email` (unique, indexed), `full_name`, `password_hash` (`bcrypt`), `created_at`.
- **`animals`:** `id` (PK), `user_id` (FK → `users.id`, indexed), `tag` (unique per user `(user_id, tag)`), `breed` (nullable), `created_at`.
- **`measurements`:** `id` (PK), `user_id` (FK → `users.id`, indexed), `animal_id` (FK → `animals.id`, nullable), `image_path`, `predicted_kg`, `actual_kg` (nullable, updatable via `PATCH`), `sticker_cm`, `model_version`, `notes`, `is_manual`, `created_at`.
- **`prediction_jobs`:** `id` (PK string), `user_id` (FK → `users.id`, indexed), `animal_id` (nullable), `request_id`, `status` (`running` / `completed` / `failed` / `cancelled`), `measurement_id` (nullable), `result_json` (TEXT), `error_code`, `error_message`, `created_at`, `updated_at`.

---

## 4. REST API Contract (`/api/v1`)
| Method & Path | Auth | Purpose |
|---|---|---|
| `GET /api/v1/health` | Public | Service status, version, DB connectivity, and whether real ML models or stub are active |
| `POST /api/v1/auth/register` | Public | Create user account, return JWT + user profile |
| `POST /api/v1/auth/login` | Public | Verify email/password, return JWT + user profile |
| `GET /api/v1/auth/me` | Bearer JWT | Return current authenticated user profile |
| `POST /api/v1/predict/sticker-preview` | Bearer JWT | **Step 1 (`Calculating dimensions...`):** Segment cow + detect circular sticker, return full preview PNG + zoomed sticker crop PNG + `(center_x, center_y, radius_px, diameter_px, scale_factor)` |
| `POST /api/v1/predict/async` | Bearer JWT | **Step 2 (Async / Mobile-Safe):** Persists a `prediction_jobs` row, returns `202 Accepted` with `{job_id, request_id, status}`, and runs full inference in the background so locking/minimizing the phone never drops a weighing |
| `GET /api/v1/predict/jobs/{job_id}` | Bearer JWT | Poll async prediction job status and fetch the completed `PredictResponse` (user-isolated, auto-saved to DB) |
| `POST /api/v1/predict` | Bearer JWT | **Step 2 (Sync Fallback):** Run full pose + 3D Depth Pro + DIP features + regression (using approved `verified_center_x/y`, `verified_radius_px` if provided), persist `Measurement`, return weight, overlay PNG, anatomical cm, and `timing_ms` |
| `PATCH /api/v1/measurements/{id}` | Bearer JWT | Record or update `actual_kg` (weighing-scale ground truth) on a saved measurement |
| `GET /api/v1/animals` | Bearer JWT | List current user's animals (newest first, with latest weight summary) |
| `POST /api/v1/animals` | Bearer JWT | Register a new animal under the current user |
| `GET /api/v1/animals/{id}` | Bearer JWT | Fetch single animal + all its historical measurements (newest first) |
| `GET /api/v1/measurements` | Bearer JWT | List current user's recent measurements (newest first) |
| `GET /api/v1/samples` | Public | List 50 bundled sample test cattle images and ground-truth weights |
| `POST /api/v1/predict/cancel/{request_id}` | Bearer JWT | Cooperatively cancel an in-flight sticker preview or weight prediction (used on queue cancel & `⚡ Now` preemption) |
| `GET /api/v1/system/memory` | Bearer JWT | Inspect backend RAM usage and active model memory mode (`on_demand` vs `keep_loaded`) |
| `PUT /api/v1/system/memory` | Bearer JWT | Switch model memory mode between `on_demand` and `keep_loaded` |
| `POST /api/v1/system/memory/offload` | Bearer JWT | Manually unload ML models from RAM and trim OS heap |

---

## 5. Live Cloud Deployment & Future Scaling
- **Current Live Production Stack:**
  1. **Frontend (Vercel):** Static `app/build/web` deployed to `https://kilomoo.vercel.app`.
  2. **Backend & ML Compute (Modal T4 GPU):** `deploy/modal_app.py` serving FastAPI on `https://m-talal-khan--kilomoo-api-fastapi-app.us-east.modal.run` (**NVIDIA T4 GPU**, 8 GB RAM, `scaledown_window=120`, persistent `kilomoo-uploads` and `kilomoo-hf-cache` volumes, secret `kilomoo-secrets`).
  3. **Database (Neon PostgreSQL):** Serverless PostgreSQL project `round-haze-08505793` (`db.py` auto-normalizes `postgresql://` → `postgresql+psycopg://`).
- **Bring Your Own Free Modal Attachment Server (Self-Hosted Option):**
  - Any user can deploy their own private serverless Modal T4 GPU server using `scripts/deploy_modal.ps1` (Windows), `scripts/deploy_modal.sh` (macOS/Linux), or `docs/DEPLOY_PROMPT.md` (AI coding agent prompt).
  - Setting `KILOMOO_DB_MODE=sqlite` (script default) stores SQLite inside the persistent `kilomoo-uploads` Modal Volume with `max_containers=1` and write-time `uploads_vol.commit.aio()` middleware — requiring only **one** Modal account (`$30/mo` free credits, `$0` spend cap). Passing a Neon/PostgreSQL `DATABASE_URL` switches to full multi-container Postgres seamlessly.
  - Web users attach their server in 1 click via `https://kilomoo.vercel.app/?server=<URL-encoded-modal-url>` (`AppState.parsePairedServerUrl`); Android APK users paste the URL in **Settings → Advanced Server & AI Memory → Server URL**.
- **Next Cloud Upgrades:**
  1. **Object Storage:** Optional S3 / Cloudflare R2 / Neon Object Storage for permanent cloud image archival.
  2. **Public Weight Auto-Download:** Auto-fetch `models/*.pt` and `regression_bundle.joblib` from GitHub Releases / Kaggle inside `deploy_modal.*` when users clone without local weight files.
