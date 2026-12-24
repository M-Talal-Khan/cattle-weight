# Final Report & Viva Talking Points (`CattleWeight`)

This file records our experimental findings, architectural improvements over the base paper, and key viva explanations so nothing is forgotten when writing the university DIP report and preparing for the final viva.

---

## 1. How We Improved Upon Paper 1 (Rozendo et al., *Smart Agricultural Technology*, 2025)

1. **Fine-Tuned Cattle Pose Model (`yolov8s-pose`) vs. Un-Finetuned MMPose:**
   - **Paper 1 limitation:** Used an off-the-shelf AnimalPose ResNet-50 MMPose model without fine-tuning on the cattle dataset (explicitly noted by the authors as an error source).
   - **Our improvement:** Fine-tuned `yolov8s-pose` directly on the dataset's 9 anatomical cattle landmarks (`withers`, `pin_bone`, `shoulder_bone`, `front_girth_top/bottom`, `rear_girth_top/bottom`, `height_top/bottom`), resolving B3 vs. B4 swapped keypoint ordering by mapping strictly **by keypoint name** rather than array index.
   - **Pose accuracy:** Achieved `0.996–1.000` keypoint detection confidence on unseen test images, and our **GT-vs-Predicted Keypoint Ablation** showed Random Forest MAE stayed nearly identical (`21.30 kg` with ground-truth keypoints vs. **`21.56 kg`** with predicted keypoints — only `0.26 kg` gap!).

2. **Fine-Tuned `yolov8s-seg` Replacing CAFE-Net:**
   - Provides both pixel-accurate cow silhouettes and bounding boxes in ~18 ms on GPU, avoiding polyp-specific CAFE-Net complexity while keeping clean masks for Depth Pro and 2D contour descriptors.

3. **Leakage-Free Animal-Grouped Split (`(batch, animal_id)`):**
   - Because animal IDs repeat across B3 and B4 and multiple side photos exist per cow, grouping the 70/15/15 split by `(batch, animal_id)` guarantees zero data leakage between training and test sets.

4. **Multi-Cue Classical DIP Sticker Detection + Red Crosshair (`+`) Reconstruction:**
   - Restricts search strictly inside the segmented cow torso mask (excluding hooves/background), prioritizing chromatic yellow/marker detection with **elliptical morphological closing (`_seal_crosshair_gaps`)** to fuse 4 yellow quadrants split by a **red/dark sniper `+` crosshair** without growing the outer circle boundary, plus **per-pixel CIE LAB annulus contrast** (preventing red `+a*` and yellow `-a*` from canceling out), with White Top-Hat & Canny/Hough fallbacks for sunlit glare.

5. **Original Contribution (Muhammad Talal Khan) — Interactive Two-Stage Sticker Selection & Verification Pipeline:**
   - **Baseline paper limitation:** Rozendo et al. (2025) run sticker scale extraction inside an offline, non-interactive batch script with a single fixed marker assumption — if glare, mud, or coat spots cause a bad contour lock, the error propagates cubically into mass ($\Delta W / W \approx 3\,\Delta r / r$, e.g., the single `179.2 kg` outlier in `07-demo-test`) with no recovery mechanism.
   - **Our design & improvement:** Designed a decoupled two-stage pipeline (`POST /api/v1/predict/sticker-preview` → visual operator confirmation + live in-memory diameter preset switching across `4.4 cm`, `20.0 cm`, or custom sizes → `POST /api/v1/predict`). Step 1 renders both the full annotated frame and a zoomed sticker lock in ~40 ms so 3D ViT depth and regression only execute on a verified scale factor.

6. **Original Contribution (Muhammad Talal Khan) — Optional True-Circle Manual Calibration & Two-Opposite-Point Foreshortening Rule:**
   - **Geometric problem in real farm photos:** Flexible stickers bent over a curved ribcage (or rigid discs photographed at an oblique angle $\theta$) project onto the image plane as an ellipse whose minor axis shrinks to $D\cos\theta$, causing area-equivalent radius $\sqrt{A/\pi} = (D/2)\sqrt{\cos\theta}$ to underestimate radius and cubically **overestimate** cattle weight.
   - **Our design & improvement:** Added an **optional hand-adjustment calibration tool** where the green reference overlay is constrained strictly to a **true 1:1 geometric circle** (never stretched into an ellipse) with a live 3.5× magnifier loupe. When a sticker is bent or angled, the operator aligns the circle so the sticker's outer boundary **touches the circle at a minimum of two opposite points** across its widest span — geometrically recovering the un-foreshortened major diameter $D$ (and rescuing `STICKER_NOT_FOUND` glare/mud frames) so 100% of field photographs remain usable.

---

## 2. Quantitative Benchmark Results vs. Paper 1

| Evaluation Protocol | Paper 1 Best (LASSO) | Our LASSO | Our OLS | Our Random Forest |
|---|---|---|---|---|
| **B3 Test (with outliers)** | 25.45 kg / 16.81% | **25.35 kg** / 17.65% | **24.03 kg** / 16.38% | **23.35 kg / 15.99%** |
| **B4 Cross-Dataset (with outliers)** | 24.56 kg / 14.23% | **21.96 kg / 14.03%** | 27.68 kg / 17.38% | **22.45 kg / 14.02%** |
| **B3 Test (outliers removed)** | — | **24.27 kg / 16.75%** | **22.35 kg / 15.14%** | **21.56 kg / 14.63%** |
| **B4 Cross-Dataset (outliers removed)** | — | **21.80 kg / 13.87%** | 23.98 kg / 14.90% | **21.76 kg / 13.61%** |
| **2D-Only Ablation (B3, no outliers)** | — | 24.80 kg / 17.11% | 22.40 kg / 15.17% | 22.45 kg / 15.12% |
| **GT Keypoints Upper Bound (B3, no outliers)** | — | **21.68 kg / 14.78%** | 22.38 kg / 15.23% | **21.30 kg / 14.60%** |

- **3D Depth Pro Ablation Takeaway:** Adding the 24 3D point-cloud features from masked Apple Depth Pro improved B3 MAE by **`0.53 kg`** for LASSO (`24.80 → 24.27 kg`) and **`0.89 kg`** for Random Forest (`22.45 → 21.56 kg`), confirming that monocular metric depth captures barrel width missing from a 2D silhouette, while also showing that a lightweight 2D-only model remains within `<1 kg` MAE for low-resource CPU deployment.
- **Why Classical Heart Girth Formula Failed (`~155 kg` MAE):** Schaeffer's tape formula expects **3D chest circumference**, whereas a 2D side-view image only measures **1D vertical chest depth** ($\approx \text{circumference} / \pi$), demonstrating why learned multi-feature regression is necessary.

---

## 3. Core Viva Questions & Crisp Answers

- **Why is the circular reference sticker mandatory, and why is it handy in the mobile app?**
  - *Projective ambiguity:* Without a reference object of known physical size at the same depth plane as the animal's flank, a small calf at 2 m and a heavy bull at 4 m span the same pixel count.
  - *Area-equivalent radius:* $r_{\text{px}} = \sqrt{A/\pi}$ normalizes every photo to `100 px = 1 reference sticker radius` ($s = r_{\text{target}} / r_{\text{px}}$), making lengths ($\times s$) and areas ($\times s^2$) distance- and camera-independent.
  - *Cubic error sensitivity:* Since weight scales with volume ($\propto s^3$), a $5\%$ error in detected sticker radius causes $\approx 15\%$ weight error — which is why accurate DIP sticker segmentation is critical.
  - *App usability:* In the `CattleWeight` Flutter app, a farmer enters their sticker diameter **once** in Settings (e.g., 5 cm or 8 cm) and can weigh cattle anywhere with any smartphone — no \$1,500 weighbridge or dangerous tape-measuring required.
- **Which classical DIP concepts from the course are used?**
  1. HSV & CIE LAB color-space segmentation (`sticker.py`)
  2. Morphological opening, closing, erosion, and **White Top-Hat transform** (`sticker.py`, `pointcloud.py`)
  3. Connected contours, convex hull, solidity, circularity, and Canny + Hough Circle transform (`sticker.py`, `features.py`)
  4. Pinhole camera back-projection and **Otsu's histogram thresholding** on 3D depth $z$-distributions (`pointcloud.py`)
  5. Region & boundary descriptors: Hu invariant moments, centroid-distance signatures (`SDCPC`), beam-angle statistics (`BAS`), and 8-directional Freeman chain codes (`CCS`) (`features.py`).
- **Why did we use Docker & Docker Compose in the architecture?**
  1. **Zero-friction PostgreSQL 16 provisioning:** Spins up an isolated `postgres:16-alpine` instance with healthchecks and persistent volumes (`postgres_data`, `uploads_data`) in one command without manual OS-level database installation.
  2. **Reproducibility across CI and cloud deployment:** Pins Python, OpenCV system libraries, and FastAPI in `backend/Dockerfile` so GitHub Actions CI and cloud container hosts (e.g. Hugging Face Spaces / AWS) run identical environments.
  3. **Hybrid local demo optimization on Windows:** On CPU laptops, running PostgreSQL in Docker while running FastAPI natively in `.venv` avoids WSL2 VM memory/CPU throttling during Apple Depth Pro inference while keeping database state containerized.

---

## 4. Field Test Results & Sticker Design Lessons

- **Sticker detection rate on 50 unseen B3 test-split photos (`07-demo-test`):** **49/50 (98%)** correctly locked onto the reference sticker using the multi-cue DIP detector inside the cow mask.
- **Why our field sticker is dark yellow, >=10 cm, rigid, with a red `+` crosshair:**
  - *Bigger (>=10 cm):* more pixels on the sticker, so a 1 px edge error is a smaller % of the radius; since weight scales ~ s^3, a 3% radius error becomes ~9% weight error.
  - *Dark/golden yellow:* stays saturated in shade (pale yellow washes out to white) and is hue-separated from brown hide (H~20-34 vs H<18 in OpenCV HSV).
  - *Stiff/rigid backing:* a flexible sticker bends around the curved flank and projects as a squashed ellipse with smaller visible area -> radius under-estimated -> scale and weight over-estimated. A rigid disc stays a flat, true circle.
  - *Red crosshair:* marks the centre for the user; the detector bridges the 4 yellow quadrants with morphological closing.
- **End-to-end single-image test (`07-demo-test`, 50 unseen B3 test photos, production pipeline, photos resized to 1280 px like a phone upload):**
  - Mean error **28.66 kg**, median error **24.20 kg**, min 0.10 kg, max 179.20 kg (2 further photos skipped: no keypoints/sticker).
  - The single 179 kg case comes from the one wrong sticker lock; removing it gives mean ~ **25.6 kg**, matching the offline benchmark (LASSO 24.27 kg, B3 test, no outliers). The median (24.2 kg) is robust to that outlier and confirms this.
  - *Viva point:* this one failure is exactly why the app has the **2-step sticker approval** ("Calculating dimensions..." -> user confirms the green circle -> predict); a farmer would reject that photo and retake it instead of getting a 179 kg error.
