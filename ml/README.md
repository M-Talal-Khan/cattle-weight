# ML Training & Kaggle Notebooks

All GPU-heavy training and dataset preprocessing run on **Kaggle Notebooks** (with the Acme AI Cattle Weight dataset attached) so we never download the ~48 GB dataset locally.

## Shared Code Rule
Notebooks must **not** duplicate DIP or feature-extraction code. Instead, each Kaggle notebook clones this repository using a GitHub token stored in **Kaggle Secrets** and installs the shared package:

```bash
pip install -e backend/
```

## Checkpointing & Validation
- Save checkpoints and intermediate artifacts (`labels.csv`, `split.csv`, `best.pt`, `features.csv`, `scaler.pkl`, `lasso.pkl`) to `/kaggle/working/`.
- Always validate new notebooks on a tiny subset (a few images, 1–2 epochs) before launching full runs.
