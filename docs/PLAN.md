# 7-Day Implementation Plan (Phase 0: University MVP)

> **Compute split:** All heavy GPU jobs and dataset processing run on **Kaggle Notebooks** (dataset attached there; never downloaded locally). Shared DIP and inference code lives in `backend/src/cattle_weight/pipeline/`, is unit-tested locally on synthetic inputs, and is installed in Kaggle via `pip install -e backend/` (cloning the private GitHub repo with a token in **Kaggle Secrets**).

---

## Day 1 — DIP Core (No GPU) + Kaggle Data Prep & Early YOLO-seg Kickoff
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **1.1** Sticker detection & scale normalization (`pipeline/sticker.py`: HSV thresholding, morphology, circularity, Hough fallback, area-equivalent radius, `target_radius_px`) + synthetic circle/ellipse tests | 2–3 h | GUIDED | Local (`backend/`) | `pytest` passes synthetic circle tests (detected radius within ±1 px, correct scale factor for 4.4 cm vs user sticker size); `ruff` clean |
| **1.2** 2D DIP shape features (`pipeline/features.py`: BC, HM, SDCPC, CH, BAS, CCS + scale-normalization rules) + synthetic circle & rectangle unit tests | 2–3 h | GUIDED | Local (`backend/`) | `pytest` passes known analytical checks (circle solidity ≈ 1 & equal centroid radii; rectangle exact perimeter/area; Hu/solidity scale invariance) |
| **1.3** Kaggle Notebook `00_data_split.ipynb`: parse B3/B4 side-view filenames, flag weight outliers, build animal-grouped `(batch, animal_id)` 70/15/15 `split.csv`, inspect mask RGB values & COCO keypoint names | 1.5–2 h | Guided Kaggle | Kaggle (CPU) | `labels.csv` & `split.csv` saved in `/kaggle/working/` & published as private Kaggle dataset; zero animal ID overlap across train/val/test |
| **Background Kaggle GPU Job 1:** `02_yolo_seg.ipynb` — smoke-test polygon conversion + 2 epochs on 20 images, then launch full `yolov8s-seg` fine-tuning (`epochs=60, patience=15, imgsz=640`, checkpoints to `/kaggle/working/`) | 1–2 h GPU | Guided Kaggle | Kaggle (T4) | Smoke test completes without errors; full run produces `best.pt` and IoU/Dice on B3 & B4 test splits (target IoU ≥ 0.95 B3, ≥ 0.93 B4) |

---

## Day 2 — Segmentation Evaluation + Pose Decision + Flutter App Scaffold
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **2.1** Review YOLO-seg test IoU/Dice (fine-tuned vs. COCO baseline) and export `best.pt` to Kaggle output dataset | 1 h | Guided Kaggle | Kaggle | Comparison table logged (COCO baseline vs. fine-tuned IoU & Dice); switching rule verified |
| **2.2** **Confirm Pose Model** (YOLOv8-pose recommended vs. MMPose) & write `pipeline/pose_utils.py` (BM + KPD features mapped by keypoint name, B3 top/bottom swap handled) + unit tests | 1.5–2 h | GUIDED | Local (`backend/`) | User confirms pose choice; `pytest` passes BM (`HG`, `BL`, `WH`, `HH`, `V`) and KPD geometry tests |
| **Background Kaggle GPU Job 2:** `03_pose.ipynb` — convert COCO keypoints (by name!) to YOLO-pose format, smoke-test 2 epochs on 20 images, then launch full `yolov8s-pose` training | 1–2 h GPU | Guided Kaggle | Kaggle (T4) | Smoke test passes; full run saves `pose_best.pt` + keypoint pixel error on test split |
| **2.3** Scaffold Flutter app `CattleWeight` (`com.talal.cattleweight`) in `app/`: `dio` API client, `Provider` state, Settings screen (`sticker_diameter_cm`, server URL, `/api/v1/health` "Test connection") | 2–3 h | GUIDED | Local (`app/`) | `flutter doctor --android-licenses` accepted; app launches on emulator/device and "Test connection" gets `200 OK` from Docker backend |

---

## Day 3 — Sticker Validation on Dataset + Flutter Capture & Result Screens
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **3.1** Kaggle Notebook `01_sticker.ipynb`: install `backend/` via `pip install -e backend/`, validate `pipeline/sticker.py` against B3/B4 ground-truth sticker masks, tune HSV ranges if needed, save `scales.csv` | 2 h | Guided Kaggle | Kaggle (CPU) | Sticker detection rate & radius error logged across B3 and B4; failure cases documented |
| **3.2** Flutter Capture & Result screens (`app/`): camera/gallery picker (`image_picker`), image compression, side-view guide overlay, upload to stub `POST /api/v1/predict`, display predicted kg + measurements + overlay PNG + 422 retake errors | 2.5–3 h | GUIDED | Local (`app/`) | Uploading a test photo from the app hits Docker `/api/v1/predict` and renders `268.4 kg` stub result + error handling on invalid files |
| **Background Kaggle GPU Job 3 (Cuttable #1):** `04_depth_pointcloud.ipynb` — smoke-test Depth Pro (`apple/DepthPro-hf`, FP16) on 5 masked test images → `pipeline/pointcloud.py` (pinhole projection, 2% downsample, Otsu z-clean), then launch resumable batch run saving `.npy` clouds | 2–3 h GPU | Guided Kaggle | Kaggle (T4) | Smoke test saves 5 cleaned `.npy` point clouds; batch job checkpoints after each image and is resumable |

---

## Day 4 — Point Cloud DIP Features + Flutter History Screen
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **4.1** Implement `pipeline/pointcloud.py` (pinhole projection, z-normalization, 2% downsampling, Otsu z-thresholding) + 3D shape features in `pipeline/features.py` (3D SDCPC, CH, BAS, CCS) + synthetic 3D point-cloud unit tests | 2.5–3 h | GUIDED | Local (`backend/`) | `pytest` passes on synthetic sphere/box point clouds; `ruff` clean |
| **4.2** Finish/resume Kaggle Depth Pro batch run (`04_depth_pointcloud.ipynb`) and save 5–10 full depth maps for report figures | 1–2 h | Guided Kaggle | Kaggle (T4) | Cleaned point clouds generated for B3 and B4 splits |
| **4.3** Flutter Animals / History screen (Cuttable #3): list registered animals (`GET /api/v1/animals`), create animal (`POST /api/v1/animals`), link prediction to animal (`animal_id`), view past measurements | 2 h | GUIDED | Local (`app/`) | Creating an animal and recording a stub prediction persists in Postgres and shows in app history |

---

## Day 5 — Full Feature Extraction, NMI Filtering & Regression Experiments (Kaggle)
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **5.1** Kaggle Notebook `05_features.ipynb`: run `pip install -e backend/` to extract all features (with GT keypoints + predicted keypoints) into `features.csv` | 1.5–2 h | Guided Kaggle | Kaggle (CPU) | `features.csv` generated with expected 84/102 columns and zero NaNs on valid samples |
| **5.2** Implement NMI filtering (`NMI > 0` on train split only) & regression module (`pipeline/regression.py`) + unit tests on synthetic data | 1.5 h | GUIDED | Local (`backend/`) | `pytest` verifies constant/random noise feature gets `NMI == 0` and is dropped |
| **5.3** Kaggle Notebook `06_regression.ipynb`: train Heart Girth baseline, OLS, `StandardScaler + LassoCV`, Random Forest on B3; run B3 test, B4 cross-test, outlier-removal experiment, 3D ablation (with vs. without Depth Pro), and GT-vs-predicted keypoints experiment; export `scaler.pkl`, `lasso.pkl`, `selected_features.json` | 2–3 h | Guided Kaggle | Kaggle (CPU) | Results tables (MAE, MAPE, R², RMSE) & comparison plots generated; model artifacts saved |

---

## Day 6 — Swap Real Pipeline into FastAPI + End-to-End Integration
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **6.1** Implement `pipeline/predict.py` real orchestration (sticker → YOLO-seg → pose → Depth Pro [if 3D ablation kept it] → DIP features → scaler + LASSO + overlay PNG) + error codes (`STICKER_NOT_FOUND`, `COW_NOT_FOUND`, `MULTIPLE_COWS`) | 2.5–3 h | GUIDED | Local (`backend/`) | Unit tests pass with mocked model outputs; error mappings return `422` with exact error codes |
| **6.2** Wire trained weights/artifacts (`models/` mounted or loaded via config, gitignored) into FastAPI `lifespan` without changing `/api/v1/predict` schema | 1.5 h | GUIDED | Local (`backend/`) | `docker compose up --build` loads models once at startup; Swagger `/docs` returns real weight prediction on a dataset test image |
| **6.3** Full End-to-End Test: Flutter app → Docker FastAPI → Postgres → real pipeline using dataset test images + invalid-image/no-sticker/no-cow error paths | 2 h | GUIDED | Local + Phone/Emulator | Logged end-to-end test passes: weight, overlay, measurements, and DB history match |

---

## Day 7 — Polish, Optional Local Cattle Test, Report & Demo Prep
| Task | Time | Mode | Where | Acceptance Check |
|---|---|---|---|---|
| **7.1** Optional real-world test on local cattle photos (documenting sticker-size sensitivity limitation) + capture latency breakdown (`timing_ms`) | 1.5 h | GUIDED | Local / App | Demo test log saved with screenshots and error cases |
| **7.2** Export report tables, ablation charts, segmentation/pose/depth visualizations into `docs/` (or report folder) | 2 h | GUIDED | Kaggle / Local | All experiment tables and figures ready for DIP report & slides |
| **7.3** Buffer, final `pytest` + `ruff` + CI green check, and demo rehearsal | 2 h | AUTO / GUIDED | Local + GitHub | CI green, `docker compose up` clean, live app → API demo works reliably |

---

## Cut List (If Behind Schedule — Cut in This Exact Order)
1. **Cut 1 — Depth Pro + 3D point cloud features:** Drop Step 4 (`04_depth_pointcloud.ipynb` and 24 3D features) and train/serve the 2D-only pipeline (78 features with YOLOv8-pose). Report 3D monocular depth width recovery as future work. *(Saves ~2–3 h GPU batch time + ~2.6 s per request, and lets the backend run fast on CPU.)*
2. **Cut 2 — Keypoint-quality ablation experiment:** Skip comparing ground-truth vs. predicted keypoints in `06_regression.ipynb` (keep predicted keypoints only).
3. **Cut 3 — Flutter History / Animals screen:** Keep Capture → Result → Settings working against `/api/v1/predict`; skip animal management UI in Flutter (DB persistence still works via API).
