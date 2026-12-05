# ML Training & Kaggle Notebooks

All GPU training and dataset preprocessing run on **Kaggle Notebooks** with the Acme AI dataset attached (never downloaded locally):
- **Dataset:** `Cattle Weight Detection Model + Dataset (12k~)` (`sadhliroomyprime/cattle-weight-detection-model-dataset-12k`)
- **Direct Kaggle URL:** `https://www.kaggle.com/dsv/8858637`

## One-Time Kaggle Setup
1. Create a read-only GitHub Fine-Grained Token (`Contents: Read-only`) for `M-Talal-Khan/cattle-weight`.
2. In Kaggle, add a Secret named **`GITHUB_TOKEN`** (**Add-ons → Secrets**) and turn **Internet ON**.
3. Use **Save Version → Save & Run All (Commit)** on each notebook so outputs are permanently saved for downstream notebooks.

## Complete Notebook Reference (`00` → `08`)

| # | File | Kaggle Name | Accelerator | Inputs to Attach (`+ Add Input`) | Saved Outputs |
|---|---|---|---|---|---|
| 0 | [00_data_split.ipynb](00_data_split.ipynb) | `00-data-split` | `None` (CPU) | Dataset (`12k~`) | `labels.csv`, `split.csv` |
| 1 | [01_sticker.ipynb](01_sticker.ipynb) | `01-sticker` | `None` (CPU) | Dataset (`12k~`) + `00-data-split` | `scales.csv` |
| 2 | [02_yolo_seg.ipynb](02_yolo_seg.ipynb) | `02-yolo-seg` | `GPU T4` | Dataset (`12k~`) + `00-data-split` | `seg_best.pt`, `seg_eval.csv` |
| 3 | [03_pose.ipynb](03_pose.ipynb) | `03-pose` | `GPU T4` | Dataset (`12k~`) + `00-data-split` | `pose_best.pt` |
| 4 | [04_depth_pointcloud.ipynb](04_depth_pointcloud.ipynb) | `04-depth-pointcloud` | `GPU T4` | Dataset (`12k~`) + `00-data-split` + `02-yolo-seg` | `pointclouds.zip`, `depth_index.csv`, `sample_depth_maps/` |
| 5 | [05_features.ipynb](05_features.ipynb) | `05-features` | `GPU T4` | Dataset (`12k~`) + `00` + `01` + `02` + `03` + `04` | `features_pred.csv`, `features_gt.csv` |
| 6 | [06_regression.ipynb](06_regression.ipynb) | `06-regression` | `None` (CPU) | `05-features` | `regression_bundle.joblib`, `regression_results.csv` |
| 7 | [07_demo_test.ipynb](07_demo_test.ipynb) | `07-demo-test` | `GPU T4` | Dataset (`12k~`) + `00` + `02` + `03` + `06` | Batch test on `NUM_TEST_IMAGES` unseen cows + MAE summary + `sample_test_images/*.jpg` |
| 8 | [08_custom_image_test.ipynb](08_custom_image_test.ipynb) | `08-custom-image-test` | `GPU T4` | `02` + `03` + `06` + **your own uploaded cattle photo(s)** | 2-step: sticker preview → approve → predicted weight |

## Deploying Trained Artifacts Locally
Download `seg_best.pt`, `pose_best.pt`, and `regression_bundle.joblib` into `models/` (gitignored), set `INSTALL_ML=true` in `.env`, and run `docker compose up --build -d`.
