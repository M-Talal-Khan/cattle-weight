# Trained Model Artifacts (`models/`)

Place the **3 trained artifacts** from Kaggle directly in this `models/` directory (all model weights and `.zip` files in this folder are gitignored):

```text
models/
├── seg_best.pt                # From Kaggle notebook: 02-yolo-seg (~24 MB)
├── pose_best.pt               # From Kaggle notebook: 03-pose (~24 MB)
└── regression_bundle.joblib   # From Kaggle notebook: 06-regression (~15 KB)
```

*(Note: **Apple Depth Pro** `apple/DepthPro-hf` downloads automatically from Hugging Face the first time the backend runs in Real AI Mode — you do not need to copy Depth Pro weights manually.)*

---

## Option A — Fastest 1-Click Download (All 3 Files Together)
Notebook `07-demo-test` automatically bundles all 3 files into `/kaggle/working/cattle_models.zip` (or paste this 4-line cell into any Kaggle session that has `02`, `03`, and `06` attached):

```python
import zipfile
with zipfile.ZipFile("/kaggle/working/cattle_models.zip", "w") as zf:
    for f in ["seg_best.pt", "pose_best.pt", "regression_bundle.joblib"]:
        zf.write(_fast_find(f), arcname=f)
```

1. In Kaggle's right sidebar under **`/kaggle/working`**, click the `⋮` menu next to **`cattle_models.zip`** → **Download**.
2. Drop `cattle_models.zip` into this `models/` folder (or extract it once here so `seg_best.pt`, `pose_best.pt`, and `regression_bundle.joblib` sit directly inside `models/`).
   - Running `.\scripts\setup_local.ps1` will also automatically unpack `cattle_models.zip` (or any outer `.zip` downloaded from Kaggle) for you!

---

## Option B — Downloading Individually From `02`, `03`, and `06`
1. Open the finished notebook on Kaggle (`02-yolo-seg`, `03-pose`, or `06-regression`).
2. Make sure you are viewing the **committed `Save & Run All` version** (not a Quick Save), then click the **Output** tab.
3. Download:
   - `seg_best.pt` *(from `02-yolo-seg`; if you downloaded the full `runs/` zip, `runs/seg/weights/best.pt` is the exact same file — rename it to `seg_best.pt`)*
   - `pose_best.pt` *(from `03-pose`; or rename `runs/pose/weights/best.pt` to `pose_best.pt`)*
   - `regression_bundle.joblib` *(from `06-regression`)*

---

## Important Chrome / Kaggle / WinRAR Note!
- **Chrome often renames `seg_best.pt` → `seg_best.zip` and `pose_best.pt` → `pose_best.zip`!** Because PyTorch `.pt` checkpoints use ZIP headers internally (`best/data.pkl`, `best/byteorder`), browsers often save them with a `.zip` extension.
  - **Do NOT extract `seg_best.zip` or `pose_best.zip`!** Simply rename their extension from `.zip` back to `.pt` (`seg_best.pt`, `pose_best.pt`) — or run `.\scripts\setup_local.ps1`, which inspects the header and renames them to `.pt` automatically!
- **Outer bundle (`cattle_models.zip`):** Contains the 3 files (`seg_best.pt`, `pose_best.pt`, `regression_bundle.joblib`) inside — extract `cattle_models.zip` once (or let `.\scripts\setup_local.ps1` unpack it automatically).
