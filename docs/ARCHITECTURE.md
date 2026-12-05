# System & UI Architecture — `CattleWeight`

## 1. Unified Multi-Platform Overview
- **Single Flutter Codebase (`app/`):** Compiles into **both**:
  - **Laptop Web App (`flutter run -d chrome` / `flutter build web`):** Adaptive macOS/iPadOS left sidebar (`≥ 800 px`), drag/file-picker image upload, zero-dependency local demo against `http://localhost:8000`.
  - **Android Mobile App (`flutter build apk`):** iOS-style translucent bottom tab bar (`< 800 px`), native phone camera capture + gallery upload, configurable server URL (`http://<LAN-IP>:8000` or tunnel/hosted URL).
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
- **`measurements`:** `id` (PK), `user_id` (FK → `users.id`, indexed), `animal_id` (FK → `animals.id`, nullable), `image_path`, `predicted_kg`, `actual_kg` (nullable, updatable via `PATCH`), `sticker_cm`, `model_version`, `created_at`.

---

## 4. REST API Contract (`/api/v1`)
| Method & Path | Auth | Purpose |
|---|---|---|
| `GET /api/v1/health` | Public | Service status, version, DB connectivity, and whether real ML models or stub are active |
| `POST /api/v1/auth/register` | Public | Create user account, return JWT + user profile |
| `POST /api/v1/auth/login` | Public | Verify email/password, return JWT + user profile |
| `GET /api/v1/auth/me` | Bearer JWT | Return current authenticated user profile |
| `POST /api/v1/predict/sticker-preview` | Bearer JWT | **Step 1 (`Calculating dimensions...`):** Segment cow + detect circular sticker, return full preview PNG + zoomed sticker crop PNG + `(center_x, center_y, radius_px, diameter_px, scale_factor)` |
| `POST /api/v1/predict` | Bearer JWT | **Step 2:** Run full pose + 3D Depth Pro + DIP features + regression (using approved `verified_center_x/y`, `verified_radius_px` if provided), persist `Measurement`, return weight, overlay PNG, anatomical cm, and `timing_ms` |
| `PATCH /api/v1/measurements/{id}` | Bearer JWT | Record or update `actual_kg` (weighing-scale ground truth) on a saved measurement |
| `GET /api/v1/animals` | Bearer JWT | List current user's animals (newest first, with latest weight summary) |
| `POST /api/v1/animals` | Bearer JWT | Register a new animal under the current user |
| `GET /api/v1/animals/{id}` | Bearer JWT | Fetch single animal + all its historical measurements (newest first) |

---

## 5. Future Cloud Scalability Path
1. **Database:** Point `DATABASE_URL` to managed PostgreSQL (RDS / Neon / Supabase) + Alembic migrations.
2. **Object Storage:** Swap `_save_upload()` from local Docker volume to S3 / Cloudflare R2 presigned URLs.
3. **Inference Compute:** Split GPU inference behind a Redis/Celery worker queue with horizontal GPU container autoscaling.
4. **Auth:** Stateless Bearer JWT contract allows seamless addition of OAuth2 / Google Sign-In without altering client routes.
