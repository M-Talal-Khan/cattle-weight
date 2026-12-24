# KiloMoo — Technical & Research Monograph

> **Live Interactive Monograph:** [https://kilomoo.vercel.app/research](https://kilomoo.vercel.app/research)

This document archives the technical architecture, Digital Image Processing (DIP) methods, 3D modeling pipeline, and benchmark evaluations behind **KiloMoo** (*Contactless Cattle Weight Estimation from a Single Side-View Photograph*).

---

## 1. Problem Formulation & Projective Scale Sensitivity

Estimating livestock mass from a single 2D camera frame requires resolving perspective scale ambiguity: a 250 kg heifer standing 2.5 m from the lens can occupy the exact same pixel area as a 500 kg bull standing 3.5 m away.

Because body mass scales proportionally with volume ($W \propto L^3$), any relative error $\varepsilon_r = \Delta r / r$ in the reference scale factor propagates **cubically** into the estimated weight:

$$\frac{\Delta W}{W} \approx \left(1 + \frac{\Delta r}{r}\right)^3 - 1 \approx 3\,\frac{\Delta r}{r}$$

A 5% error in sticker radius causes roughly a 15% error in predicted weight. Whereas the baseline literature (Botazzo Rozendo et al., 2025) runs scale extraction inside a blind offline script where any contour mis-detection or curved sticker silently corrupts mass predictions, **Muhammad Talal Khan introduced two original calibration improvements in KiloMoo**:

1. **Two-Stage Interactive Sticker Selection & Verification Pipeline:**
   - **Stage A (`/api/v1/predict/sticker-preview`):** Runs cow segmentation and classical DIP sticker detection first, returning the annotated preview and a zoomed sticker lock while supporting instant in-memory switching across physical marker diameters (`4.4 cm` dataset marker, `20.0 cm` field disc, or custom saved sizes) without re-uploading.
   - **Stage B (`/api/v1/predict`):** Passes the confirmed coordinates (`verified_center_x`, `verified_center_y`, `verified_radius_px`) into 3D point-cloud and biometric feature extraction, preventing cubic scale outliers before heavy GPU inference runs.
2. **Optional True-Circle Manual Calibration & Two-Opposite-Point Bent-Sticker Rule:**
   - When a sticker bends across a cow's ribcage or tilts at angle $\theta$ relative to the camera plane, perspective foreshortening compresses the perpendicular minor axis ($D\cos\theta$) while the tangent major axis preserves the true physical diameter $D$ (so naive area-equivalent $\sqrt{A/\pi}$ underestimates radius and overestimates weight).
   - KiloMoo keeps automatic DIP detection as the fast default, and provides an **optional manual calibration mode** whose overlay is constrained strictly to a **true geometric circle** (`radius_px`) with a live 3.5× zoom loupe. For bent or angled stickers, the operator sizes and positions the circle so the sticker's outer edge **touches the circle at a minimum of two opposite points** across its widest span — geometrically recovering the true un-foreshortened diameter $D$ and rescuing occluded or harsh-glare frames so 100% of field photographs can be calibrated.

---

## 2. Six-Stage Computer Vision & DIP Pipeline

All training notebooks (`ml/00`–`06`) and the live FastAPI server (`backend/src/cattle_weight/pipeline/`) execute the exact same Python package:

1. **Instance Segmentation (`YOLOv8s-seg` + COCO Spotted-Coat Fallback):**
   - Isolates the primary side-view cattle silhouette (`M_cow`) from barn walls, fences, handlers, and ground clutter.
   - Retains the largest connected foreground component and fills interior mask holes so coat markings do not corrupt contour perimeter or solidity.
   - Falls back lazily to a general COCO `cow` class mask if high-contrast piebald/spotted hides fragment the fine-tuned mask.
2. **Classical DIP Reference Sticker Detection (`pipeline/sticker.py`):**
   - Searches strictly inside the segmented cow mask using a multi-tier HSV yellow saturation ladder (`S >= 80 / 52 / 28`) plus White Top-Hat filtering for shaded flanks.
   - Applies elliptical morphological closing (`_seal_crosshair_gaps`) so red/black `+` center crosshairs on field stickers do not split the yellow disc into four quadrants.
   - Scores candidate contours jointly on circularity ($4\pi A / P^2$), interior pixel fill, and per-pixel CIELAB annulus contrast against surrounding hide (`98.0%` detection rate on unseen test frames).
3. **9-Landmark Anatomical Pose (`YOLOv8s-pose`, `pipeline/pose_utils.py`):**
   - Localizes 9 skeletal landmarks across the side torso and limbs (withers, back, hip/hook, pin bone, shoulder, elbow/chest, knee, fetlock, hoof), with a mask-contour geometric fallback when keypoint confidence drops on out-of-domain breeds.
4. **Masked Monocular Depth & 3D Point Cloud Cleaning (`Apple Depth Pro`, `pipeline/pointcloud.py`):**
   - Masks out background clutter before monocular ViT depth estimation (`float16` on NVIDIA T4 GPU) and back-projects cow pixels into metric 3D coordinates $(X, Y, Z)$.
   - Strips boundary halo leakage along the legs and dorsal line using **1D Otsu depth thresholding** combined with **3D radius/statistical outlier removal**.
5. **102 Biometric Shape & Volumetric Descriptors (`pipeline/features.py`):**
   - **2D Mask Descriptors (12) & Pose Biometrics (66):** Scaled contour area, perimeter, circularity, aspect ratio, extent, solidity, 2D PCA major/minor axes, log Hu invariant moments, anatomical lengths, pairwise landmark distances, and joint angles.
   - **3D Point-Cloud Descriptors (24):** Torso depth thickness percentiles, 3D bounding dimensions, convex-hull / slice volume proxies, and 3D PCA eigenvalues capturing barrel roundness invisible in flat 2D silhouettes.
   - Every classical DIP shape extractor is unit-tested on analytical synthetic geometries (circles, rectangles, spheres) in `backend/tests/`.
6. **NMI Feature Selection & L1 LASSO Regression (`pipeline/regression.py`):**
   - Filters features carrying positive Normalized Mutual Information ($\text{NMI}(X_j, y) > 0$) with scale mass, standardizes via z-scores, and fits cross-validated `LassoCV` to handle collinearity among pairwise skeletal distances.

---

## 3. Dataset Split & Evaluation Summary

- **Dataset:** Side-view cattle frames from *Cattle Weight Detection Model + Dataset (12k~)* by Acme AI Ltd. (`CC BY 4.0`), batches **B3 (2,603 images)** and **B4 (1,945 images)** — **4,548 frames total**.
- **Leakage-Free Splitting (`00_data_split.ipynb`):** 70 / 15 / 15 train / validation / test split grouped strictly by **animal ID** so multiple frames of the same animal never cross between training and evaluation sets.
- **Key Findings (`06_regression.ipynb`):**
  - Combining **2D + Pose + 3D Depth Pro features** consistently outperforms 2D-only and single-dimension Heart Girth baselines.
  - Cross-batch evaluation on 1,945 unseen **B4** cattle reaches **`21.80 kg` MAE** with `LassoCV` (and **`21.56 kg` MAE** with Random Forest on held-out B3 test cattle, within `0.26 kg` of the ground-truth keypoint upper bound of `21.30 kg`).

---

## 4. Production Architecture

- **Frontend:** Unified Flutter codebase (`app/`) deployed to **Vercel** ([https://kilomoo.vercel.app](https://kilomoo.vercel.app)) and compiled as a standalone **Android APK** (`com.talal.cattleweight`).
- **Backend:** FastAPI + SQLModel (`backend/`) running on **Modal Serverless NVIDIA T4 GPU** (`deploy/modal_app.py`) with cooperative request cancellation and on-demand VRAM lifecycle management.
- **Database:** Serverless PostgreSQL 16 on **Neon** with per-user JWT isolation, real-vs-AI weight reconciliation, Average Daily Gain (ADG) analytics, and CSV herd reporting.

---

*Author: Muhammad Talal Khan · Dataset Attribution: Acme AI Ltd. (CC BY 4.0) · Reference Methodology: Botazzo Rozendo et al., Smart Agricultural Technology (2025).*
