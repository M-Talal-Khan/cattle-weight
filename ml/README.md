# ML Training & Kaggle Notebooks

All GPU training and dataset preprocessing run on **Kaggle Notebooks** with `Cattle Weight Detection Model + Dataset (12k)` attached (never downloaded locally).

## One-Time Kaggle Setup
1. Create a read-only GitHub Personal Access Token (`Contents: Read-only`) for `M-Talal-Khan/cattle-weight`.
2. In Kaggle, add a Secret named **`GITHUB_TOKEN`** (**Add-ons → Secrets**) and turn **Internet ON**.
3. Every notebook clones the repo using `GITHUB_TOKEN` and runs `pip install -e backend/` so Kaggle uses the exact same DIP/ML code as FastAPI.

## Notebook Run Order (1-Day 2D Sprint)
1. [00_data_split.ipynb](00_data_split.ipynb) *(CPU)* — Inspect dataset layout, parse B3/B4 side-view labels, flag outliers, create animal-grouped `split.csv`, inspect `Pixel/` RGB colors and `Vector/` COCO keypoint names.
2. [01_sticker.ipynb](01_sticker.ipynb) *(CPU)* — Validate DIP sticker detection vs. `Pixel/` sticker masks, export `scales.csv`.
3. [02_yolo_seg.ipynb](02_yolo_seg.ipynb) *(T4 GPU)* — Convert `Pixel/` cow masks to YOLO polygons, smoke-test 2 epochs, fine-tune `yolov8s-seg`, export `seg_best.pt`.
4. [03_pose.ipynb](03_pose.ipynb) *(T4 GPU)* — Map `Vector/` COCO keypoints **by name** (handling B3/B4 order swap), smoke-test 2 epochs, fine-tune `yolov8s-pose`, export `pose_best.pt`.
5. [05_features.ipynb](05_features.ipynb) *(CPU/GPU)* — Extract 78 scale-normalized 2D features (`34` mask + `44` pose) into `features_pred.csv`.
6. [06_regression.ipynb](06_regression.ipynb) *(CPU)* — Run NMI filtering, compare Heart Girth / OLS / LASSO / Random Forest (B3 test, B4 cross-test, outlier removal), export `regression_bundle.joblib`.

*(Depth Pro 3D point clouds `04_depth_pointcloud` were cut for the 1-day sprint per `docs/DECISIONS.md` and documented as future work.)*

## Deploying Trained Artifacts Locally
Download `seg_best.pt`, `pose_best.pt`, and `regression_bundle.joblib` from `/kaggle/working/` into the local `models/` folder (gitignored), enable `INSTALL_YOLO=true` in `docker-compose.yml` build args, and restart `docker compose up --build -d`.
