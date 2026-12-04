# ML Training & Kaggle Notebooks

All GPU training and dataset preprocessing run on **Kaggle Notebooks** with `Cattle Weight Detection Model + Dataset (12k)` attached (never downloaded locally).

## One-Time Kaggle Setup
1. Create a read-only GitHub Personal Access Token (`Contents: Read-only`) for `M-Talal-Khan/cattle-weight`.
2. In Kaggle, add a Secret named **`GITHUB_TOKEN`** (**Add-ons → Secrets**) and turn **Internet ON**.
3. Every notebook clones the repo using `GITHUB_TOKEN` and runs `pip install -e backend/` so Kaggle uses the exact same DIP/ML code as FastAPI.

## Complete Notebook Run Order (Nothing Skipped)
1. [00_data_split.ipynb](00_data_split.ipynb) *(CPU)* — Inspect dataset layout, parse B3/B4 side-view labels, flag outliers, create animal-grouped `split.csv`, inspect `Pixel/` RGB colors and `Vector/` COCO keypoint names.
2. [01_sticker.ipynb](01_sticker.ipynb) *(CPU)* — Validate DIP sticker detection vs. `Pixel/` sticker masks, export `scales.csv`.
3. [02_yolo_seg.ipynb](02_yolo_seg.ipynb) *(T4 GPU)* — Convert `Pixel/` cow masks to YOLO polygons, smoke-test 2 epochs, fine-tune `yolov8s-seg`, evaluate COCO baseline vs. fine-tuned IoU/Dice, export `seg_best.pt`.
4. [03_pose.ipynb](03_pose.ipynb) *(T4 GPU)* — Map `Vector/` COCO keypoints **by name** (handling B3/B4 order swap), smoke-test 2 epochs, fine-tune `yolov8s-pose`, export `pose_best.pt`.
5. [04_depth_pointcloud.ipynb](04_depth_pointcloud.ipynb) *(T4 GPU)* — Smoke-test 5 images, run resumable `apple/DepthPro-hf` (FP16) on masked cows → pinhole projection, 2% downsampling, Otsu z-cleaning → save `.npy` point clouds + 5 sample depth maps.
6. [05_features.ipynb](05_features.ipynb) *(CPU/GPU)* — Extract all 102 scale-normalized features (`34` 2D mask + `44` pose + `24` 3D point cloud) into `features_pred.csv` and `features_gt.csv`.
7. [06_regression.ipynb](06_regression.ipynb) *(CPU)* — Run NMI filtering + all 5 report experiments (Heart Girth, OLS, LASSO, Random Forest; B3 test & B4 cross-test; outlier removal; 3D ablation; GT vs. predicted keypoints), export `regression_bundle.joblib`.

## Deploying Trained Artifacts Locally
Download `seg_best.pt`, `pose_best.pt`, and `regression_bundle.joblib` from `/kaggle/working/` into `models/` (gitignored), enable `INSTALL_YOLO=true` in `docker-compose.yml` (plus `transformers`/`accelerate` if the exported bundle includes 3D features), and run `docker compose up --build -d`.
