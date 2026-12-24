# Deploy Your Own Free KiloMoo Server on Modal (AI Agent Prompt & Manual Guide)

KiloMoo is free to use at scale using a **Bring Your Own Free Cloud Server** model. Instead of everyone sharing one developer's GPU quota, you can attach your own serverless **Modal T4 GPU** backend (Modal includes **\$30/month in free Starter credits** — idle time costs \$0, and a \$0 spend cap prevents surprise charges).

> **Important Modal requirement:** Modal requires verifying a payment card on file before unlocking live HTTPS URLs and T4 GPUs, even if you keep your spend limit at \$0 above the free \$30/month credits.

---

## Option A — Paste This Prompt Into Any AI Coding Agent (Antigravity, Claude Code, Cursor, Codex)

Open this repository in your editor and paste the block below:

```text
Set up and deploy my own private KiloMoo serverless backend on Modal following these steps:

1. Check if the Modal CLI is installed (`modal --version` or `backend/.venv/Scripts/modal.exe`). If missing, install it with `pip install modal`.
2. Check if I am signed in to Modal (`modal profile current`). If not, run `modal setup` and pause so I can sign in via the browser (remind me to add a card with a $0 extra spend limit on modal.com if Modal asks for verification before enabling T4 GPUs).
3. Check if `models/seg_best.pt`, `models/pose_best.pt`, and `models/regression_bundle.joblib` exist locally. Tell me before continuing if they are missing (the server still boots in demo stub mode without them).
4. Run the repo's deploy script:
   - On Windows PowerShell: `.\scripts\deploy_modal.ps1`
   - On macOS/Linux: `bash ./scripts/deploy_modal.sh`
   (Use the default persistent-volume SQLite mode so I only need a single Modal account — or ask me first if I prefer connecting a PostgreSQL/Neon DATABASE_URL instead.)
5. Verify the returned `https://*.modal.run/api/v1/health` URL returns HTTP 200 with `"database":"connected"`.
6. Give me:
   - My live Modal API URL
   - My 1-click KiloMoo Web pairing link: `https://kilomoo.vercel.app/?server=<URL-encoded-API-URL>`
   - Instructions to paste the API URL into the Android app under Settings -> Advanced Server & AI Memory -> Server URL.

Safety rules: Never print or commit my `JWT_SECRET_KEY`, `DATABASE_URL`, or `.env`. Do not modify app source files during deployment.
```

---

## Option B — 1-Command Manual Script

### Windows (PowerShell)
```powershell
.\scripts\deploy_modal.ps1
```

### macOS / Linux
```bash
chmod +x scripts/deploy_modal.sh
./scripts/deploy_modal.sh
```

### Optional: Use Neon / External PostgreSQL Instead of SQLite
By default, `deploy_modal` stores SQLite inside your persistent Modal Volume (`kilomoo-uploads`) and pins `max_containers=1` so only **one cloud account** is needed. To use Neon PostgreSQL instead (recommended if sharing one server across multiple people):

```powershell
.\scripts\deploy_modal.ps1 -DatabaseUrl "postgresql://user:pass@host/neondb?sslmode=require"
```

```bash
./scripts/deploy_modal.sh "postgresql://user:pass@host/neondb?sslmode=require"
```

---

## Connecting Your Server to KiloMoo (Zero App Rebuild Needed)

- **Web App (1-Click):** Open the printed pairing link:
  `https://kilomoo.vercel.app/?server=https%3A%2F%2F<your-workspace>--kilomoo-api-fastapi-app.us-east.modal.run`
  KiloMoo automatically saves your server URL and clears any old session token from another server.
- **Android APK:** Open **Sign In** → expand `Server: ...` (or **Settings → Advanced Server & AI Memory → Server URL**), paste your `https://*.modal.run` URL, and tap **Save & Test Connection**.
- **Async Background Safety:** Predictions run via `POST /api/v1/predict/async` with job polling (`GET /api/v1/predict/jobs/{job_id}`), so locking or minimizing your phone while a weighing finishes won't interrupt the calculation.
