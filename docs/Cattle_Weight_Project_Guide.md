# Cattle Weight Estimation from a Single Side-View Image: Final Project Guide

**Course:** Digital Image Processing (DIP), semester project
**Deliverables:** trained model pipeline, FastAPI backend, Flutter mobile application, report
**Timeline:** 2–3 weeks
**Base paper (Paper 1):** G. Botazzo Rozendo, M. Dadi, A. Franco, A. Lumini, "Cattle weight estimation using 2D side-view images and estimated depth-based 3D modeling," *Smart Agricultural Technology*, vol. 12, 101099, 2025. doi:10.1016/j.atech.2025.101099

> **Folder layout:** this guide references images in the `figures/` folder. Keep the Markdown file and the `figures/` folder together. Mermaid diagrams render on GitHub, in the VS Code Markdown preview and at https://mermaid.live.

---

## 1. Project Pipeline

![Project pipeline](figures/fig1_pipeline.png)

*Figure 1. The complete project pipeline. Colours mark the type of each stage: DIP (blue), deep learning (purple), machine learning and statistics (green), data and deployment (grey).*

<details>
<summary>Mermaid version of Figure 1 (editable)</summary>

```mermaid
flowchart TD
    IN["Input: side-view RGB image<br/>cow + reference sticker"] --> S1["1. Sticker detection + scale normalisation (DIP)"]
    S1 --> S2["2. Segmentation: YOLO-seg (alt: CAFE-Net) (DL)"]
    S2 -- "mask bounding box" --> S3["3. Pose estimation: MMPose or YOLOv8-pose (DL)"]
    S2 -- "masked image" --> S4["4. Depth Pro (DL) → point cloud → Otsu cleaning (DIP)"]
    S3 --> KP["Keypoints"]
    S2 --> MK["2D mask"]
    S4 --> PC["3D point cloud"]
    KP --> S5["5. Feature extraction (DIP)"]
    MK --> S5
    PC --> S5
    S5 --> S6["6. NMI feature filtering (ML)"]
    S6 --> S7["7. Regression: LASSO (main), OLS, Random Forest (ML)"]
    S7 --> S8["8. Evaluation: MAE, MAPE, R², RMSE"]
    S8 --> S9["9. Deployment: FastAPI + Flutter app"]
```
</details>

---

## 2. Implementation Steps at a Glance

| Step | What it does | Method / model | Type | Why it is needed | Output |
|---|---|---|---|---|---|
| **0. Data + split** | Parses weights from filenames, cleans labels, creates one train/val/test split grouped by animal | pandas; B3 + B4 **side-view** only | Data | Every later step depends on a clean, leakage-free split | `labels.csv`, `split.csv` |
| **1. Sticker detection + scaling** | Finds the circular reference sticker and rescales the image so the sticker radius is 100 px | HSV thresholding, morphology, contours, circularity, Canny / Hough, resizing | **DIP** | Removes the effect of camera distance; one pixel then means the same real length in every image | Scale factor *s* |
| **2. Segmentation** | Separates the cow from the background | **YOLO-seg** (fine-tuned); CAFE-Net as alternative | DL | All shape features and the depth input require a clean cow mask | Binary mask, bounding box |
| **3. Pose estimation** | Locates anatomical keypoints | **Option 1:** MMPose ResNet-50 (AnimalPose); **Option 2:** YOLOv8-pose fine-tuned on the dataset (decision pending) | DL | Body measurements (girth, length, heights) are defined between anatomical landmarks | Keypoints |
| **4. Depth + point cloud** | Estimates per-pixel depth, builds and cleans a 3D point cloud | **Depth Pro** (DL) on the masked image; pinhole projection, 2% downsampling, Otsu on the z-histogram (DIP) | DL + **DIP** | A side view has no width information; depth recovers an approximate 3D shape | Cleaned point cloud |
| **5. Feature extraction** | Converts keypoints, mask and cloud into numbers | Distances, contour, Hu moments, centroid signature, convex hull, beam angles, chain codes | **DIP** | Regression needs a numeric description of size and shape | `features.csv` (≈84 or ≈102 columns) |
| **6. NMI filtering** | Removes features that carry no information about weight | Normalised mutual information, keep NMI > 0 | ML / statistics | Drops constant and useless features; captures non-linear relevance | Selected feature list |
| **7. Regression** | Learns a mapping from features to weight | **LASSO** (main), OLS, Random Forest; heart girth formula as baseline | ML | Predicts a continuous value (kg); LASSO handles many overlapping features | Trained scaler + model |
| **8. Evaluation** | Measures accuracy and generalisation | MAE, MAPE, R², RMSE; B3 test + B4 cross-test; IoU / Dice | ML | Compares results with the paper and supports the report | Results tables and plots |
| **9. Deployment** | Serves the pipeline to users | Flutter frontend · FastAPI middle layer · Python inference backend + SQLite | Software | Turns the model into a usable application | Working app |

---

## 3. Decision Summary

### 3.1 Kept from Paper 1
| Item | Detail |
|---|---|
| Side-view images only | The paper's central premise; no dorsal or rear camera required |
| Sticker-based scale normalisation | Sticker radius normalised to 100 px |
| Deep learning for segmentation, pose and depth | DL components remain DL, as in the paper |
| MMPose (as Option 1) | Top-down ResNet-50 pre-trained on AnimalPose |
| Depth Pro on the masked image | The paper showed that masking improves the depth map |
| Point cloud processing | Pinhole projection, z-normalisation, 2% downsampling, Otsu thresholding on the z-histogram |
| Feature groups | BM, KPD, BC, HM, SDCPC, CH, BAS, CCS (2D and 3D) |
| NMI > 0 filtering | Computed on the training data only |
| LASSO as the main model | The paper's best model |
| Metrics and protocol | MAE, MAPE, B3 test, B4 cross-dataset test, outlier-removal experiment |

### 3.2 Changed or added
| Change | Reason |
|---|---|
| **CAFE-Net → YOLO-seg** (CAFE-Net kept as alternative) | Simple to install and fine-tune, fast inference, also provides the bounding box needed by the pose model. CAFE-Net is used only if YOLO is clearly worse (Section 4.3). |
| **Pose estimation: two options** (decision pending) | Option 2 (YOLOv8-pose fine-tuned on the dataset's own keypoints) addresses the paper's stated weakness that MMPose was not fine-tuned |
| **Split grouped by animal ID** | Prevents the same animal from appearing in both training and test sets |
| **Per-batch sticker handling** | B3 and B4 appear to use physically different stickers |
| **User sticker size conversion in the app** | Allows any known sticker size on new cattle |
| **R² and RMSE added** | Extra metrics for the report |
| **3D ablation experiment** | Measures whether the point-cloud features improve accuracy; decides whether the app needs Depth Pro |
| **Random Forest kept as the non-linear check** | Also provides feature importance for the report |

### 3.3 Removed or made optional
| Item | Status |
|---|---|
| Stepwise regression, ANN | Backups only; neither improved on LASSO in the paper |
| Rear-view images | Excluded |
| Tail-to-neck distance (TDN) | Dropped if Option 2 (YOLOv8-pose) is chosen: no matching keypoints |
| Storing full depth maps | Not stored; only cleaned point clouds are saved (a few depth maps kept for figures) |

### 3.4 Considered and rejected
| Option | Reason for rejection |
|---|---|
| Replacing the DL steps with classical methods (e.g. GrabCut) | Decision to keep the paper's DL components |
| Public GitHub repository `Cattle-Phenotyping-master` | Different method (keypoints + XGBoost, no cow mask) and no licence; used only as a source of dataset insights |
| Ready-made Roboflow cattle segmentation models | API-only or very small training sets; unknown quality |
| Hugging Face cattle YOLO models (`KZHIwEI/mdpianimal-models`, `nsagatov1/cattle-detection-yolov8`) | Detection only, not segmentation; the second is for aerial imagery |
| Depth Anything V2 | Kept only as a fallback; it gives relative depth without a focal length |

### 3.5 Pending decision
- **Pose estimation:** Option 1 (MMPose) or Option 2 (YOLOv8-pose). See Section 4.4.

---

## 4. Step-by-Step Details

### 4.1 Step 0: Data Preparation and Split

**Dataset:** Kaggle "Cattle Weight Detection Model + Dataset (12k)" by Acme AI Ltd. (CC BY 4.0), batches **B3** (2,588 side-view images, 36–621 kg) and **B4** (1,934 side-view images, 69–307 kg), as used in Paper 1. Only side-view images are used.

| Task | Detail |
|---|---|
| Location | Work directly in a Kaggle notebook with the dataset attached; do not download the full dataset (about 48 GB) |
| Labels | Parse weight, animal ID and batch from the filenames into `labels.csv` |
| Cleaning | Plot weight histograms per batch; flag implausible labels (the paper found adult cows labelled 36 kg and 73 kg) |
| Split | 70 / 15 / 15 train / validation / test, **grouped by (batch, animal ID)**; animal IDs repeat across batches, so the batch must be part of the key |
| Reuse | The **same split** is used for YOLO fine-tuning, pose fine-tuning, NMI and regression |
| Mask colours | Print the unique colours of a few masks (`Pixel/` folder) to identify the cow and sticker classes |
| Keypoints | Keypoint annotations are COCO JSON files in `Vector/`. In B3, the top/bottom keypoint order is swapped relative to B4, so always map keypoints **by name**, never by position. |

---

### 4.2 Step 1: Sticker Detection and Scale Normalisation (DIP)

**Purpose.** Every animal carries a circular sticker of fixed size, which serves as a ruler in the image. Without it, a cow photographed from closer would appear larger and be predicted heavier.

> **Analogy:** a coin placed next to an object in a photograph. The camera distance is unknown, but the coin's size is known, so the object's size can be inferred.

**Detection procedure**

| # | Operation | OpenCV |
|---|---|---|
| 1 | Colour thresholding in HSV space (range tuned on the sticker class of the dataset masks) | `cv2.cvtColor`, `cv2.inRange` |
| 2 | Morphological opening and closing to remove specks and fill gaps | `cv2.morphologyEx` |
| 3 | Candidate blobs | `cv2.findContours` |
| 4 | Selection by circularity (4π·Area / Perimeter² ≈ 1) and plausible size; Canny + Hough circles as confirmation or fallback | `cv2.Canny`, `cv2.HoughCircles` |
| 5 | Area-equivalent radius r = √(Area / π), which is robust to the elliptical appearance of a sticker on a curved body | NumPy |

**Scaling.** Scale factor *s* = 100 / *r*. Either resize the image (`cv2.resize`, `INTER_AREA` when shrinking, `INTER_LINEAR` when enlarging) or, more efficiently, compute features on the original image and multiply **lengths by s** and **areas by s²**. Hu moments, solidity and angles are scale-invariant and need no correction.

**Physical sticker size**

| Source | Information |
|---|---|
| Paper 1 | Not stated; the paper works in "100 px = one sticker radius" units |
| Dataset creator (Acme AI) | Not published; check the PDF inside the dataset folder first |
| Independent estimate (public repository `Cattle-Phenotyping-master`, derived from the heart girth formula, not measured) | **B3 ≈ 15.3 cm² (≈ 4.4 cm diameter); B4 ≈ 79.3 cm² (≈ 10 cm diameter)** |

**Consequences**
1. Training does not require the physical size; normalised pixel units are sufficient.
2. B3 and B4 should be treated as different scales: train and evaluate per batch, or add a batch indicator feature if they are combined.
3. For new images the physical size matters, as described below.

**Using a sticker of any size on new cattle.** The app asks once for the sticker diameter in cm. The pipeline then converts the image to the training scale:

> **target radius (px) = 100 × (user sticker diameter ÷ training sticker diameter)**

**Worked example** (training on B3, training sticker ≈ 4.4 cm):

| Quantity | Value |
|---|---|
| Training scale | radius 2.2 cm = 100 px, i.e. **45.45 px/cm** |
| User sticker | 6 cm diameter (radius 3 cm) |
| Detected radius in the photo | 30 px |
| Target radius | 100 × 6 / 4.4 = **136.4 px** |
| Scale factor | 136.4 / 30 = **4.55** |
| Check | 136.4 px / 3 cm = **45.45 px/cm**, identical to training |

**Photography guidelines for new cattle:** a solid, bright circular sticker (5–10 cm) similar in colour to the dataset sticker; placed on the side of the body facing the camera; straight side view at 3–5 m with the whole animal in frame.

**Validation on own cattle:** compare predictions against a weighing scale (best) or a heart girth tape measurement (approximate). A consistent over- or under-estimation indicates an error in the assumed training sticker size. Because weight scales roughly with volume, a 5% error in sticker size can produce an error of about 15% in weight; this should be reported as a limitation.

---

### 4.3 Step 2: Segmentation (YOLO-seg, with CAFE-Net as Alternative)

**Purpose.** Produces the binary cow mask used for masking the image before depth estimation and for all contour-based features. It also provides the bounding box used by the pose model.

| | CAFE-Net (Paper 1) | **YOLO-seg (chosen)** |
|---|---|---|
| Accuracy | IoU 0.974 / Dice 0.950 (B3); IoU 0.953 / Dice 0.927 (B4) | Slightly coarser edges; close after fine-tuning |
| Setup | Designed for polyp segmentation; public code not confirmed | `pip install ultralytics` |
| Speed | Slower (transformer) | Fast |
| Bounding box | No | Yes |
| Risk within 3 weeks | High | Low |

**Fine-tuning plan**

| # | Step |
|---|---|
| 1 | Kaggle notebook with a T4 GPU and the dataset attached |
| 2 | Use the animal-grouped split from Step 0 |
| 3 | Convert the B3/B4 masks to YOLO polygon labels: select the cow colour → binary mask → morphological clean-up → `cv2.findContours` → largest contour → `cv2.approxPolyDP` (small epsilon) → normalise coordinates to 0–1 → write `0 x1 y1 … xn yn`. Resize images to about 1024 px width. |
| 4 | Download **CattleSegment** (Roboflow `cattledetector/cattlesegment-60nea`, CC BY 4.0; the dataset used to train CAFE-Net in Paper 1) in YOLOv8 segmentation format. Remap its class to 0 and add it to the training set only. Confirm that it exports polygon labels; if not, use the B3/B4 masks alone. |
| 5 | `data.yaml` with `names: {0: cow}` |
| 6 | Train: `YOLO("yolov8s-seg.pt").train(data="data.yaml", imgsz=640, epochs=60, patience=15, batch=16)` (about 1–2 h on a T4) |
| 7 | Predict on the test split with `retina_masks=True`; keep the largest cow instance; compute IoU and Dice against the ground-truth masks |
| 8 | Also evaluate the COCO-pretrained model without fine-tuning ("cow" is a COCO class) for a before/after comparison |
| 9 | Save `best.pt` for the backend |

**Switching rule.** Keep YOLO if it is within about 0.02 IoU of the paper (IoU ≥ 0.95 on B3, ≥ 0.93 on B4). Try CAFE-Net only if YOLO falls below this **and** at least one week of buffer remains.

**Report wording:** "CAFE-Net was replaced by YOLOv8-seg, fine-tuned on the same CattleSegment dataset, for implementation simplicity and inference speed; segmentation quality was verified with IoU and Dice against the values reported in the base paper."

**Note.** The sticker also appears as a class in the masks, but sticker detection remains the classical DIP method of Step 1.

**Licence:** Ultralytics YOLO is AGPL-3.0, which is acceptable for coursework.

---

### 4.4 Step 3: Pose Estimation (Decision Pending)

**Purpose.** Keypoints are anatomical landmarks. The distances between them give the body measurements a farmer would take with a tape. Keypoints give **lengths and heights only**; body **width** comes from Step 4.

![Pose estimation options](figures/fig2_pose_estimation.png)

*Figure 2. The two candidate pose estimation options and the measurements each provides (schematic illustration, not model output).*

| | **Option 1: MMPose** (paper-faithful) | **Option 2: YOLOv8-pose** (fine-tuned) |
|---|---|---|
| Model | Top-down ResNet-50, pre-trained on AnimalPose | YOLOv8-pose fine-tuned on the dataset's annotated keypoints |
| Training | None | About 1–2 h on Kaggle |
| Keypoints | 20 general animal points: eyes, ears, nose, throat, withers, tail base, elbows, knees, paws | 9 cattle points: withers, pin bone, shoulder bone, front girth top/bottom, rear girth top/bottom, height top/bottom |
| Strengths | Full skeleton, including legs and head | Accurate girth, length and height points; same library as segmentation |
| Weaknesses | Not fine-tuned (an error source named in the paper); difficult installation (version conflicts) | No leg or head points; differs from the paper |
| KPD features | 20 | 36 (all pairs of the 9 points) |
| Total features | ≈ 84 | ≈ 102 |

**Measurement mapping for Option 2**

| Paper measurement | From the dataset keypoints |
|---|---|
| Heart girth (HG) | front girth top ↔ front girth bottom |
| Body length (BL) | shoulder bone ↔ pin bone |
| Withers height (WH) | withers ↔ ground line (height bottom) |
| Hip height (HH) | pin bone ↔ ground line |
| h (for volume) | withers ↔ pin bone |
| Volume V | π(HG / 2)² × h |
| Additional | rear girth (RG), body height (BH) |
| Tail-to-neck (TDN) | No equivalent; dropped |

**Report experiment (either option):** compare the weight error when features are computed from **ground-truth keypoints** against **predicted keypoints**, which shows how much keypoint quality matters.

---

### 4.5 Step 4: Depth Estimation and Point Cloud

**Purpose.** A side photograph contains no information about body width. Depth Pro estimates the distance of each pixel from the camera, which allows an approximate 3D shape to be built from the single side image.

> **Analogy:** a pin-art toy. Each pin protrudes by a different amount and together they form a 3D surface. Depth Pro decides how far each pixel's "pin" protrudes; the point cloud is the resulting surface.

| # | Operation | Type |
|---|---|---|
| 1 | Masked input: the image multiplied by the YOLO mask (background set to zero) | DIP |
| 2 | **Depth Pro** (Hugging Face `apple/DepthPro-hf`): depth map in metres and focal length in pixels | DL |
| 3 | Pinhole projection for cow pixels only: **x = (u − cₓ)·d / f, y = (v − c_y)·d / f, z = d** | DIP |
| 4 | z-axis inversion and normalisation so the nearest point of the animal has z = 0 | DIP |
| 5 | Downsampling to 2% of the points | DIP |
| 6 | Noise removal with **Otsu's threshold** on the histogram of z-values | DIP |
| 7 | 3D features: SDCPC (7), CH (3), BAS (7), CCS (7) = 24 | DIP |

**Model choice:** Depth Pro, as in the paper. Fallback: Depth Anything V2 (relative depth only; the focal length must then be assumed).

**Minimal inference code**

```python
import torch
from PIL import Image
from transformers import DepthProImageProcessorFast, DepthProForDepthEstimation

processor = DepthProImageProcessorFast.from_pretrained("apple/DepthPro-hf")
model = DepthProForDepthEstimation.from_pretrained("apple/DepthPro-hf").to("cuda").eval()

image = Image.open("masked_cow.jpg").convert("RGB")
inputs = processor(images=image, return_tensors="pt").to("cuda")
with torch.no_grad():
    outputs = model(**inputs)
post = processor.post_process_depth_estimation(outputs, target_sizes=[(image.height, image.width)])[0]
depth = post["predicted_depth"]        # metres, shape (H, W)
focal = float(post["focal_length"])    # pixels
```

**Practical points**
- Run the full dataset once on Kaggle (roughly 1–2 s per image on a T4, about 1.5–2.5 h in total). Half precision (`torch_dtype=torch.float16`) can be tried to save memory.
- **Do not store full depth maps.** Process each image directly into a cleaned point cloud and save only that, plus the focal length (`.npy`). Keep 5–10 full depth maps for report figures.
- Make the loop resumable (skip images already processed).

**3D ablation experiment:** train LASSO with and without the 24 point-cloud features. If the 3D features help, keep them. If they add little, the app can omit Depth Pro, which makes it much faster, and the comparison is still reported.

---

### 4.6 Step 5: Feature Extraction (DIP)

**Inputs:** keypoints (Step 3), 2D mask (Step 2), cleaned point cloud (Step 4) and scale factor *s* (Step 1). Runs on the CPU.

A **contour** is the outline of the cow mask, returned by `cv2.findContours` as a list of (x, y) points. Most 2D features are measurements of this outline.

> **Analogy:** placing the mask on paper and tracing around it with a pen. The traced line is the contour.

![Mask features](figures/fig3_mask_features.png)

*Figure 3. Shape features computed with OpenCV on an example side-view mask (synthetic mask, real computation): contour, convex hull, bounding box and centroid spokes (left); the centroid-distance signature used by SDCPC (centre); Freeman chain-code direction counts used by CCS (right).*

| Group | Source | Count | Question it answers | How it is computed | Analogy |
|---|---|---|---|---|---|
| **BM**: body measurements | Keypoints | 6 (Opt. 1) / 8 (Opt. 2) | What are the tape measurements? | Keypoint distances; V = π(HG/2)²·h | A farmer's tape measure |
| **KPD**: keypoint distances | Keypoints | 20 / 36 | What are the skeletal proportions? | Distances between keypoint pairs | — |
| **BC**: basic contour | Mask | 3 | How big is it? | Bounding box width and height (`cv2.boundingRect`), perimeter (`cv2.arcLength`) | The smallest box the cow fits in, and the string needed to go around its outline |
| **HM**: Hu moments | Mask | 7 | What is the overall shape? | `cv2.moments` → `cv2.HuMoments`, then −sign·log₁₀\|·\| | A shape fingerprint that ignores position, size and rotation |
| **SDCPC**: centroid distances | Mask + cloud | 7 + 7 | How is the body spread around its centre? | Distance from the centroid to every contour point; mean, std, 25th/75th percentile, min, max, median | Spokes of a wheel from hub to rim |
| **CH**: convex hull | Mask + cloud | 3 + 3 | How full or compact is the body? | Hull area, hull perimeter, solidity = area ÷ hull area (`cv2.convexHull`; `scipy.spatial.ConvexHull` in 3D) | A rubber band stretched around the silhouette; a well-fed cow fills more of it |
| **BAS**: beam angle statistics | Mask + cloud | 7 + 7 | In which directions does the body extend? | Angles of the centroid spokes (`np.arctan2`); the same 7 statistics | The directions of the wheel's spokes |
| **CCS**: chain code statistics | Mask + cloud | 7 + 7 | How smooth or irregular is the outline? | Freeman 8-direction codes (0 = right, 2 = up, 4 = left, 6 = down) between consecutive contour points; counts per direction; the same 7 statistics | Turn-by-turn directions for walking around the cow |

**Mini example of a chain code:** walking clockwise around a 2 × 2 square gives the codes `0, 6, 4, 2` (right, down, left, up); each direction occurs once.

**Totals:** 26 + 34 + 24 = **84** with MMPose; 44 + 34 + 24 = **102** with YOLOv8-pose.

**3D versions:** the paper does not specify how chain codes, beam angles and the hull perimeter are computed on the point cloud. A reasonable interpretation, to be stated in the report, is to compute them on the boundary of the cleaned cloud projected onto the x–y plane, and to use `scipy.spatial.ConvexHull` for the 3D hull.

**Rules**
1. Multiply lengths by *s* and areas by *s²*. Hu moments, solidity and angles need no scaling.
2. Unit-test every feature function on synthetic shapes with known answers (circle: solidity ≈ 1 and equal centroid distances; rectangle: known perimeter and area).
3. Output one row per image: `image_id, batch, animal_id, weight, split, feature_1 … feature_N` in `features.csv`.

All of these operations belong to the DIP topics of boundary following, representation (chain codes, signatures) and description (moment invariants, convex hull, region descriptors).

---

### 4.7 Step 6: NMI Feature Filtering

**Purpose.** For each feature, NMI answers: *if this value is known, how much does it reveal about the weight?* NMI = 0 means no information; such features are removed.

> **Analogy:** guessing a person's height from shoe size (informative) versus birth month (uninformative). NMI filtering removes the "birth month" features.

**Why NMI rather than correlation:** correlation detects only linear relationships, whereas NMI also captures non-linear ones (for example, volume grows with the cube of length).

**Formula (Paper 1):** NMI(X, Y) = I(X; Y) / (H(X) + H(Y)), where I is mutual information and H is entropy.

**In the paper:** 3 of 84 features had NMI = 0 (maximum beam angle, minimum chain code, maximum chain code; all nearly constant), so 81 were kept.

**Implementation:** discretise each feature and the weight into about 10 equal-frequency bins; compute I with `sklearn.metrics.mutual_info_score` and H with `scipy.stats.entropy`; keep NMI > 0. **Use the training split only.**

---

### 4.8 Step 7: Regression

**Purpose.** Learns a formula that maps the features to a number (weight in kg).

> **Analogy:** plotting size against weight for many animals and drawing the best-fit line; for a new animal, its weight is read from the line. With many features the idea is the same in more dimensions.

**Selected models (three models + one baseline)**

| Role | Model | Purpose | Paper 1 result (trained on B3, B3 test) |
|---|---|---|---|
| Baseline | **Heart girth formula** (girth² × length / 300) | The classical rule to beat | 40.69 kg / 24.63% |
| Linear baseline | **OLS** | Shows the benefit of LASSO's penalty | 25.70 kg / 17.02% |
| **Main model (deployed)** | **LASSO** | Suppresses redundant features (width, perimeter and body length all measure size) | **25.45 kg / 16.81%** |
| Non-linear check | **Random Forest** | Tests for non-linear relationships; provides feature importance | 25.89 kg / 17.01% |

> **Analogy for LASSO:** a strict teacher with a fixed budget, who "pays" only the most useful features and sets the rest to zero.

**Backups (used only if needed)**

| Situation | Backup |
|---|---|
| All three models perform poorly | ANN (3 × 64, ReLU, Adam, as in the paper) |
| LASSO keeps too many or too few features | Ridge or ElasticNet |
| A small, explainable formula is wanted | Stepwise regression (p-value or AIC) |
| Random Forest overfits (train error far below test error) | Limit `max_depth`, raise `min_samples_leaf`, or try XGBoost |

**Procedure**
1. `StandardScaler` fitted on the training split (LASSO needs features on equal scales).
2. `LassoCV` selects the penalty strength by cross-validation.
3. Train on B3; evaluate on the B3 test split and on B4 (cross-dataset).
4. Repeat after removing label outliers.
5. Save the scaler and the LASSO model with `joblib` for the backend.

---

### 4.9 Step 8: Evaluation and Report Experiments

**Metrics:** MAE (kg), MAPE (%), plus R² and RMSE. IoU and Dice for segmentation. Keypoint pixel error, if Option 2 is chosen.

**Experiments for the report**

| # | Experiment | Question answered |
|---|---|---|
| 1 | YOLO-seg: COCO pre-trained vs fine-tuned, against the paper's IoU / Dice | Is the segmentation good enough? |
| 2 | Ground-truth vs predicted keypoints (and MMPose vs YOLOv8-pose, if time allows) | How much does keypoint quality affect weight error? |
| 3 | LASSO with vs without the 3D point-cloud features | Is Depth Pro worth its cost? |
| 4 | Heart girth formula vs OLS vs LASSO vs Random Forest; B3 test and B4 cross-test | Which model is best, and does it generalise? |
| 5 | With vs without label-outlier removal | How much do label errors limit accuracy? |
| 6 | Optional: real photographs of local cattle with a known weight | Does it work outside the dataset? |

**Results table template**

| Model | B3 MAE | B3 MAPE | B4 MAE (cross) | B4 MAPE (cross) |
|---|---|---|---|---|
| Heart girth formula | | | | |
| OLS | | | | |
| **LASSO** | | | | |
| Random Forest | | | | |

**Paper 1 reference results (for comparison)**

| Model (trained on B3) | B3 test MAE / MAPE | B4 cross-test MAE / MAPE |
|---|---|---|
| OLS | 25.70 kg / 17.02% | 24.78 kg / 14.41% |
| **LASSO** | **25.45 kg / 16.81%** | **24.56 kg / 14.23%** |
| Random Forest | 25.89 kg / 17.01% | 24.96 kg / 14.41% |
| ANN | 26.07 kg / 17.13% | 27.22 kg / 15.92% |
| Stepwise (AIC) | 25.96 kg / 17.22% | 25.25 kg / 14.60% |

Other reference values: heart girth formula 40.69 kg / 24.63% (B3) and 53.65 kg / 31.36% (B4); LASSO trained and tested on B4 20.46 kg / 12.91%; after outlier removal, LASSO 17.63 kg / 11.62% (B3) and 17.55 kg / 10.02% (B4).

---

### 4.10 Step 9: Deployment (Frontend, Middle Layer and Backend)

![App workflow](figures/fig4_app_flow.png)

*Figure 4. App workflow. A failed sticker or cow detection returns an error and the user retakes the photograph.*

<details>
<summary>Mermaid version of Figure 4 (editable)</summary>

```mermaid
flowchart LR
    subgraph APP["Flutter app"]
        A1["Set sticker size (once)"] --> A2["Take side photo"] --> A3["Upload image (POST /predict)"]
        E["Error: retake photo"]
        A4["Show result: weight, overlay, measurements"]
    end
    subgraph API["FastAPI backend"]
        B1["Detect sticker + scale (DIP)"] --> B2["Segment cow (YOLO-seg)"] --> B3["Keypoints + depth"] --> B4["Features → LASSO → kg"]
    end
    A3 --> B1
    B1 -. "no sticker" .-> E
    B2 -. "no cow" .-> E
    E --> A2
    B4 --> A4
```
</details>

#### 4.10.1 System architecture (three layers)

![System architecture](figures/fig5_architecture.png)

*Figure 5. Three-layer architecture: Flutter frontend, FastAPI middle layer and Python inference backend.*

| Layer | Recommended option | Responsibility | Why this option |
|---|---|---|---|
| **Frontend** | **Flutter (Dart)** | Photo capture, upload, results, history, settings | Required by the project; one code base for Android and iOS |
| **Middle layer** | **FastAPI (Python) + Uvicorn** | REST endpoints, request validation, image pre-processing, orchestration of the pipeline, error mapping, response formatting | Same language as the models (no extra service hop); automatic Swagger documentation at `/docs`; Pydantic validation; asynchronous; fast to build |
| **Backend** | **Python inference engine + SQLite** | Loads all models once at start-up, runs the DIP and DL pipeline, stores prediction history | All models (Ultralytics, PyTorch, Transformers, OpenCV, scikit-learn) are Python; SQLite needs no server |

The middle layer and the backend run in the **same Python process**: FastAPI (`api/`) imports the inference package (`pipeline/`). They are separate *logical* layers, which keeps the code clean without the cost of running two services.

**Alternatives considered**

| Alternative | Verdict |
|---|---|
| Flask instead of FastAPI | Works, but no built-in validation or automatic API docs |
| Node.js / Express gateway + separate Python model service | Adds a second service and network hop; unnecessary for one app |
| On-device inference (TFLite / ONNX in Flutter) | Not feasible for three DL models (Depth Pro alone has about 950M parameters) within the timeline |
| Firebase (Firestore + Storage) instead of SQLite | Optional if cloud-synced history is wanted; not required |
| Celery + Redis job queue | Only needed for many concurrent users; a synchronous request is sufficient here |

#### 4.10.2 Frontend: Flutter

| Area | Recommended choice | Notes |
|---|---|---|
| State management | **Provider** (simplest); Riverpod if already familiar | Holds settings, current request state and history |
| Photo capture | **`image_picker`** (camera + gallery) | Show a guide overlay: side view, whole animal, sticker visible |
| Image compression | **`flutter_image_compress`** | Resize to about 2048 px on the long side before upload (keeps the sticker readable, speeds up upload) |
| Networking | **`dio`** | Multipart upload, upload progress, timeouts (60–90 s, since Depth Pro takes several seconds) |
| Settings | **`shared_preferences`** | Sticker diameter (cm) and server URL |
| Local history | **`hive`** (or `sqflite`) | Past predictions with thumbnail, date and weight |
| Permissions | **`permission_handler`** | Camera and storage permissions |
| Charts (optional) | **`fl_chart`** | Weight history of an animal over time |

**Screens**

| Screen | Content |
|---|---|
| Home / History | List of past predictions; button to start a new measurement |
| Capture | Camera or gallery, with on-screen instructions and a silhouette guide |
| Result | Predicted weight (kg), image with mask and keypoint overlay, key measurements (cm), clear error messages with a "Retake" button |
| Settings | Sticker diameter (cm), server URL, "Test connection" button (calls `/health`) |

**Suggested Flutter structure**

```
app/lib/
├── main.dart
├── models/prediction.dart          # PredictionResult, Measurements (fromJson)
├── services/api_client.dart        # dio: predict(), health()
├── services/history_store.dart     # hive box for past results
├── state/app_state.dart            # Provider: settings, loading, last result
└── screens/
    ├── home_screen.dart  capture_screen.dart  result_screen.dart  settings_screen.dart
```

**Connecting to the backend during development**

| Setup | Server URL |
|---|---|
| Android emulator → backend on the same laptop | `http://10.0.2.2:8000` |
| Physical phone → laptop on the same Wi-Fi | `http://<laptop LAN IP>:8000` |
| Phone → Colab GPU backend | HTTPS tunnel URL from ngrok or Cloudflare Tunnel |

Plain HTTP on Android requires `android:usesCleartextTraffic="true"` in `AndroidManifest.xml` (development only); tunnels provide HTTPS.

#### 4.10.3 Middle layer: FastAPI

**Endpoints**

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | Server and model status (used by the app's "Test connection") |
| POST | `/predict` | Multipart form: `image`, `sticker_diameter_cm`; returns the prediction |
| GET | `/history` | Optional: past predictions stored on the server |

**Responsibilities**
1. **Validation:** Pydantic schemas; accept only JPEG/PNG; reject files above about 10 MB; check `sticker_diameter_cm` is within a sensible range (2–20 cm).
2. **Pre-processing:** apply the **EXIF orientation** (phone photos are often stored rotated; use `PIL.ImageOps.exif_transpose`), convert to RGB, and limit the size.
3. **Orchestration:** call the pipeline in order; measure the time of each stage for the report.
4. **Error mapping:** convert pipeline failures into clear codes.
5. **Response formatting:** weight, measurements, overlay image (base64 PNG) and model version.

**Response (`200 OK`)**

```json
{
  "weight_kg": 268.4,
  "sticker": {"found": true, "radius_px": 30.0, "scale_factor": 4.55},
  "measurements_cm": {"heart_girth": 71.2, "body_length": 128.5, "withers_height": 112.0, "hip_height": 115.3},
  "overlay_png_base64": "<mask and keypoints drawn on the photo>",
  "timing_ms": {"sticker": 40, "segmentation": 120, "pose": 90, "depth": 2600, "features": 150, "regression": 2},
  "model_version": "lasso_b3_v1"
}
```

**Errors (`422`)**

| Code | Meaning | App message |
|---|---|---|
| `STICKER_NOT_FOUND` | No circular sticker detected | "Sticker not visible. Retake the photo with the sticker facing the camera." |
| `COW_NOT_FOUND` | No cow segmented | "No cow detected. Take a side view with the whole animal in frame." |
| `MULTIPLE_COWS` | More than one large cow instance | "Photograph one animal at a time." |
| `INVALID_IMAGE` | Unreadable or unsupported file | "Unsupported image. Use a JPEG or PNG photo." |

#### 4.10.4 Backend: inference engine and storage

| Component | Choice | Notes |
|---|---|---|
| Model loading | FastAPI **lifespan** event loads YOLO-seg, the pose model, Depth Pro, the scaler and LASSO **once** | Loading per request would take tens of seconds |
| Inference | `torch.inference_mode()`, GPU if available, half precision for Depth Pro | Depth Pro dominates latency (a few seconds on a GPU) |
| Classical DIP | `pipeline/sticker.py`, `pipeline/pointcloud.py`, `pipeline/features.py` | The same code as the training notebooks, which guarantees identical features |
| Regression | `joblib.load("scaler.pkl")`, `joblib.load("lasso.pkl")` | Feature order is saved with the model and checked at load time |
| Storage | **SQLite** via **SQLModel** (table: id, timestamp, weight, sticker size, image path) + an `uploads/` folder | No database server required |
| Packaging | **Docker** image (CUDA base) with pinned versions | Reproducible on a laptop, Colab or a server |
| Experiment tracking (optional) | **MLflow** for runs, metrics and the final model | Strengthens the report's reproducibility |

**Hosting options for the demonstration**

| Option | GPU | Suitability |
|---|---|---|
| **Laptop with an NVIDIA GPU** (same Wi-Fi as the phone) | Yes | **Best for the live demonstration** |
| **Colab GPU + ngrok / Cloudflare Tunnel** | Yes (T4) | Good free option; the URL changes each session |
| Hugging Face Spaces (Docker, free tier) | No (CPU) | Acceptable only if the 3D ablation shows Depth Pro can be dropped |
| Render / Railway free tiers | No | Not suitable: memory limits are too small for Depth Pro |

**Demonstration strategy:** use dataset test images (which carry the correct sticker) for the main demonstration; show photographs of local cattle as an additional real-world test, with the sticker-size limitation stated.

---

## 5. Compute Platform

| Task | Platform | Reason |
|---|---|---|
| Data preparation, YOLO fine-tuning, pose, Depth Pro, features, regression | **Kaggle** | Dataset already attached (no 48 GB download); free T4 GPU (about 30 h per week); stable sessions |
| Quick experiments on a few images; demo backend | Colab or laptop | Convenient for interactive work; Colab is not suited to the full dataset |

Save intermediate outputs (labels, split, masks, keypoints, point clouds, `features.csv`, trained models) to `/kaggle/working` and publish them as a private Kaggle dataset so that later notebooks can reuse them.

---

## 6. Implementation Timeline (3 Weeks)

| Day | Task | Output |
|---|---|---|
| **Week 1: data and preprocessing** | | |
| 1 | Kaggle setup, label parsing, cleaning, animal-grouped split, mask colours | `labels.csv`, `split.csv` |
| 2 | Sticker detection and scaling; verification against the sticker masks | Scale factors |
| 3 | YOLO-seg: label conversion, CattleSegment download, fine-tuning, IoU / Dice | `best.pt`, segmentation results |
| 4 | Pose estimation (chosen option): MMPose inference, or YOLOv8-pose label conversion and fine-tuning | Keypoints |
| 5–6 | Depth Pro on masked images → point clouds → Otsu cleaning (resumable batch job) | Cleaned point clouds |
| 7 | Checks and buffer | — |
| **Week 2: features, models and backend** | | |
| 8–9 | Feature functions with unit tests; full feature extraction | `features.csv` |
| 10 | NMI filtering | Feature list |
| 11–12 | Heart girth baseline, OLS, LASSO, Random Forest; cross-dataset test; outlier and 3D ablation experiments | Results tables, plots |
| 13–14 | FastAPI middle layer (`/health`, `/predict`), model loading at start-up, SQLite history, Docker image; tests via Swagger `/docs` | Working API |
| **Week 3: app, testing and report** | | |
| 15–17 | Flutter app: Provider state, `dio` client, settings, capture, result and history screens | Working app |
| 18 | End-to-end testing; error handling; optional real-cattle test | Test log |
| 19–20 | Report, slides and demonstration video | Deliverables |
| 21 | Buffer | — |

**Priority if time runs short**

| Priority | Items |
|---|---|
| Must have | Sticker scaling, YOLO-seg, pose estimation, Depth Pro + point cloud, features, NMI, LASSO + OLS, MAE/MAPE, FastAPI, Flutter app |
| Should have | Random Forest, cross-dataset test, outlier and 3D ablation experiments, segmentation IoU / Dice |
| Nice to have | Keypoint-quality experiment, ANN, stepwise regression, real-cattle test |

---

## 7. Project Structure

```
cattle-weight/
├── notebooks/
│   ├── 00_data_split.ipynb          # labels, cleaning, animal-grouped split
│   ├── 01_sticker.ipynb             # detection + scale factors
│   ├── 02_yolo_seg.ipynb            # label conversion, training, IoU / Dice
│   ├── 03_pose.ipynb                # MMPose or YOLOv8-pose
│   ├── 04_depth_pointcloud.ipynb    # Depth Pro → cleaned point clouds
│   ├── 05_features.ipynb            # features.csv
│   └── 06_regression.ipynb          # NMI, models, experiments, tables
├── src/
│   ├── sticker.py  segmentation.py  pose.py  depth.py
│   ├── features.py                  # BM, KPD, BC, HM, SDCPC, CH, BAS, CCS
│   └── predict.py                   # full single-image pipeline
├── tests/test_features.py           # synthetic-shape unit tests
├── api/                             # middle layer (FastAPI)
│   ├── main.py                      # app, lifespan (loads models), routes
│   ├── schemas.py                   # Pydantic request / response models
│   └── db.py                        # SQLModel + SQLite history
├── models/                          # seg best.pt, pose weights, scaler.pkl, lasso.pkl
├── Dockerfile                       # CUDA base image, pinned requirements
└── app/                             # Flutter frontend (see Section 4.10.2)
```

The `src/` package is the backend inference engine; the same code is used by the training notebooks and by the API.

---

## 8. Cautions and Limitations

1. **Sticker size is not published.** The training sticker size is an estimate; errors scale roughly with the cube of the size error. Check the dataset's PDF first.
2. **Different stickers in B3 and B4.** Do not treat the two batches as the same physical scale.
3. **Label noise.** Some weights are implausible; report results with and without outlier removal.
4. **Camera angle is not corrected,** only distance (an error source identified in the paper).
5. **Single domain.** All data are Bangladeshi cattle from one collection programme; performance on other breeds or camera setups is not guaranteed.
6. **No ground-truth 3D.** Point-cloud features are validated only indirectly (NMI and the ablation experiment).
7. **Data leakage.** Always use the animal-grouped split, and fit every scaler, filter and model on the training data only.
8. **Licences.** Dataset CC BY 4.0 (attribution to Acme AI Ltd. required); Ultralytics AGPL-3.0; Depth Pro research use; the related GitHub repositories (Section 9) have no licence and must not be copied.

---

## 9. Related GitHub Repositories

**No public repository implementing Paper 1 was found** (searched November 2026), and the paper states that its data are available on request rather than releasing code. The repositories below solve closely related problems and are useful **as references only**. **None of them has a licence file, so their code must not be copied into the submission**; read them for ideas and cite them if their ideas are used.

| Repository | What it does | Relevance to this project |
|---|---|---|
| [Rajvardhan-Desai/Cattle-Phenotyping-master](https://github.com/Rajvardhan-Desai/Cattle-Phenotyping-master) | Weight from one side-view image of the **same Kaggle dataset** (B3 + B4) with the sticker; YOLOv8s-pose keypoints, per-batch sticker calibration, XGBoost; Streamlit demo | **Highest:** dataset parsing, B3 keypoint-order issue, per-batch sticker size estimates, animal-grouped splits |
| [srkamd/yolov8-cow-segmentation](https://github.com/srkamd/yolov8-cow-segmentation) | Custom YOLOv8n-seg training for cow instance segmentation with polygon labels (notebook, `data.yaml`) | **Step 2:** reference for YOLO-seg label format and training |
| [harsha-io-dev/Cattle-Weight-Volume-Estimation](https://github.com/harsha-io-dev/Cattle-Weight-Volume-Estimation) | Multi-camera RGB-D: segmentation, point-cloud fusion, DBSCAN and statistical outlier removal, convex-hull volume, **LASSO** regression | **Steps 4 and 7:** point-cloud cleaning, hull-based volume and LASSO training (uses depth cameras, not monocular depth) |
| [Nisarg0403/BAIF_CV_project](https://github.com/Nisarg0403/BAIF_CV_project) | Smartphone weight estimation: YOLOv8-seg + DeepLabV3+, scale-calibrated measurements, XGBoost, heart girth (Schaeffer) benchmark, REST API with capture-quality checks | **Step 9:** end-to-end system design and API ideas |
| [Anish-S-tech/cow_weight_reg](https://github.com/Anish-S-tech/cow_weight_reg) (CowScale) | Side-view photo → YOLOv8 cow check (COCO class 19) → EfficientNetV2 regression; Android app + Flask server | **Step 9:** "exactly one cow" input guard and app flow. Caution: it applies a fixed ×2.1 calibration factor to its outputs. |

---

## 10. References

1. G. Botazzo Rozendo, M. Dadi, A. Franco, A. Lumini, "Cattle weight estimation using 2D side-view images and estimated depth-based 3D modeling," *Smart Agricultural Technology*, vol. 12, 101099, 2025.
2. Acme AI Ltd. / S. Roomy et al., "Cattle Weight Detection Model + Dataset (12k)," Kaggle, 2024. https://www.kaggle.com/dsv/8858637 (CC BY 4.0).
3. CattleDetector, "CattleSegment dataset," Roboflow Universe. https://universe.roboflow.com/cattledetector/cattlesegment-60nea (CC BY 4.0).
4. G. Liu et al., "CAFE-Net: Cross-Attention and Feature Exploration Network for polyp segmentation," *Expert Systems with Applications*, vol. 238, 121754, 2024.
5. Ultralytics YOLOv8 / YOLO11 documentation. https://docs.ultralytics.com
6. MMPose Contributors, "OpenMMLab Pose Estimation Toolbox and Benchmark," https://github.com/open-mmlab/mmpose, 2020.
7. A. Bochkovskii et al., "Depth Pro: Sharp Monocular Metric Depth in Less Than a Second," arXiv:2410.02073, 2024. https://github.com/apple/ml-depth-pro
8. M.-K. Hu, "Visual pattern recognition by moment invariants," *IRE Transactions on Information Theory*, vol. 8, no. 2, pp. 179–187, 1962.
9. P. A. Estévez, M. Tesmer, C. A. Pérez, J. M. Zurada, "Normalized mutual information feature selection," *IEEE Transactions on Neural Networks*, vol. 20, no. 2, pp. 189–201, 2009.
10. R. Desai, "Cattle-Phenotyping-master," GitHub repository (dataset insights only; no licence). https://github.com/Rajvardhan-Desai/Cattle-Phenotyping-master
