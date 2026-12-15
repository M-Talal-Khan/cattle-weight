---
title: KiloMoo API
emoji: 🐄
colorFrom: blue
colorTo: indigo
sdk: docker
app_port: 7860
---

# KiloMoo Backend — Hugging Face Spaces + Neon Deployment

Free always-available cloud deployment for **KiloMoo**:
- **Compute:** Hugging Face Spaces (`Docker`, `CPU Basic · 2 vCPU · 16 GB RAM`, \$0/month). Auto-sleeps after 48h of inactivity and wakes automatically in ~30–60s on request.
- **Database:** [Neon](https://neon.tech) Free PostgreSQL (\$0/month). Auto-scales to zero and wakes in ~1–2s on the first query with no manual unpausing.

## 1. Create the Neon Database
1. Sign up at [neon.tech](https://neon.tech) and create a free PostgreSQL project.
2. Copy the connection string (for example `postgresql://user:pass@ep-xxx.region.aws.neon.tech/neondb?sslmode=require`).
3. Replace `postgresql://` with `postgresql+psycopg://` so SQLModel uses `psycopg3`:
   ```text
   postgresql+psycopg://user:pass@ep-xxx.region.aws.neon.tech/neondb?sslmode=require
   ```
   *(Tables `users`, `animals`, and `measurements` are created automatically on startup.)*

## 2. Create & Configure the Hugging Face Space
1. Go to [huggingface.co/new-space](https://huggingface.co/new-space).
2. Choose:
   - **Space name:** e.g. `kilomoo-api`
   - **SDK:** `Docker` (Blank)
   - **Hardware:** `CPU basic · 2 vCPU · 16 GB` (Free)
3. Open **Settings → Variables and secrets** on your Space and add:
   - Secret `DATABASE_URL`: your `postgresql+psycopg://...?sslmode=require` Neon URI
   - Secret `JWT_SECRET_KEY`: any long random string
   - Variable `MODEL_MEMORY_MODE`: `on_demand`

## 3. Push the Backend & Weights to the Space
Clone your new Space repo locally, enable Git LFS for the model files (`~68 MB` total), copy the files from this repo, and push:
```powershell
git lfs install
git clone https://huggingface.co/spaces/<YOUR_HF_USER>/kilomoo-api
cd kilomoo-api

git lfs track "*.pt" "*.joblib"

# From your cattle-weight repo root, copy:
# - deploy/huggingface/Dockerfile  -> ./Dockerfile
# - deploy/huggingface/README.md   -> ./README.md (keep your HF YAML header at top)
# - backend/                       -> ./backend/
# - models/                        -> ./models/
# - sample_images/                 -> ./sample_images/

git add .
git commit -m "Deploy KiloMoo API to Hugging Face Spaces"
git push
```
Once the Space shows **Running**, test:
```text
https://<YOUR_HF_USER>-kilomoo-api.hf.space/api/v1/health
```

## 4. Connect Your Phone App
- **Instant (no rebuild):** Open **KiloMoo → Settings → Server URL** and paste `https://<YOUR_HF_USER>-kilomoo-api.hf.space`.
- **Permanent standalone APK:**
  ```powershell
  cd app
  flutter build apk --release --dart-define=API_BASE_URL=https://<YOUR_HF_USER>-kilomoo-api.hf.space
  ```
