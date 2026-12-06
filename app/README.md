# CattleWeight — Unified Flutter Web & Mobile Application

Precision optical biometry interface for contactless cattle weight estimation (`com.talal.cattleweight`), connecting to the local or remote FastAPI computer-vision backend (`/api/v1`).

---

## 1. Design Philosophy

CattleWeight is designed as a **Graphite Optical Instrument** rather than a generic dark-mode dashboard:

- **Scientific Computer-Vision Identity:** Preserves an interactive photogrammetric **Spiderweb / Triangulation Particle Backdrop** (`AuroraBackground`) with spring-damped pointer repulsion and zero intrusive cursor circles, evoking 3D point-cloud and anatomical mesh geometry.
- **Restrained Commercial Craftsmanship:** Replaces rainbow gradients, neon glows, and decorative badges with calibrated dark-graphite surface tiers, 1px machined borders, recessed telemetry wells, and high-legibility tabular typography. Zero green accents are used anywhere in the palette.
- **Calculated Asymmetry over Uniform Grids:** Uses deliberate asymmetric Bento proportions (`7:5`, `8:4`, `5:7`, unequal vertical stacks, and full-width editorial anchors) across `1280px–1400px` viewports so wide screens feel composed and editorial without empty side margins or stretched line lengths (`610px–760px` max copy measure).
- **Purposeful Motion & Interactivity:** Every control communicates real state or physical intuition—from toggling segmentation/pose/point-cloud layers on the Overview specimen viewport to dragging pixel radius error (`Δr`) in the About page’s cubic scale-error simulator.

---

## 2. Color System & Typography

Implemented in [`lib/theme/apple_hig.dart`](lib/theme/apple_hig.dart) via `HigColors` and `HigTypography`.

### Color Tokens

| Semantic Role | Editorial Slate (Light — Default) | Graphite Instrument (Dark) | Purpose |
| :--- | :--- | :--- | :--- |
| `canvas` | `#F7F9FC` | `#0A0D12` | Base viewport backdrop behind particle mesh |
| `surfaceWell` | `#F1F5F9` | `#0E1219` | Recessed code, formula, and telemetry wells |
| `card` | `#F7FFFFFF` (+ soft architectural shadow) | `#DD121721` | Primary Bento & section cards |
| `cardSolid` | `#FFFFFF` | `#131822` | Modals, dialogs, and solid surfaces |
| `cardElevated` | `#F8FAFC` | `#1A212E` | Selected queue cards and hover fills |
| `separator` | `#E2E8F0` | `#232C3D` | 1px structural hairlines |
| `borderHover` | `#94A3B8` | `#394863` | Interactive hover border state |
| `label` | `#0F172A` | `#F1F5F9` | Primary headings and metric figures |
| `secondaryLabel` | `#475569` | `#94A3B8` | Body copy (`15.4px–18px`, `height: 1.56–1.65`) |
| `tertiaryLabel` | `#64748B` | `#64748B` | Muted captions and coordinate labels |
| `accent` | `#2563EB` | `#38BDF8` | Precision optical blue/cyan accent |
| `amber` | `#D97706` | `#F59E0B` | Physical yellow calibration disc indicators |
| `red` | `#DC2626` | `#EF4444` | Destructive actions & high scale-drift alerts |

### Dual-Font Hierarchy (`google_fonts`)

- **Editorial & UI Sans (`Inter`):** Tight negative tracking on display headlines (`54px`, `-2.0` tracking, `1.06` line height) and section headings (`24px–30px`, `-0.7` to `-0.95` tracking), paired with calm, readable body copy (`13.5px–16.5px`).
- **Technical Monospace (`JetBrains Mono` via `HigTypography.mono`):** Used with `FontFeature.tabularFigures()` for architectural section indices (`01 // PROJECTIVE SCALE CALIBRATION`), mathematical operators, pixel/cm telemetry, queue stages, and latency bars.

---

## 3. Layout & Responsive Breakpoints

| Viewport Tier | Breakpoint | Navigation & Grid Reflow Behavior |
| :--- | :--- | :--- |
| **Large Desktop** | `>= 1140px` | `1360px–1400px` max containers; About page displays a sticky `236px` left **Monograph Index Rail** (`01`–`08`) alongside the scrollable technical sections. |
| **Desktop / Laptop** | `860px – 1139px` | Authenticated shell renders a collapsible frosted sidebar (`256px` expanded ↔ `76px` icon-only rail with tooltips and live queue count badge); Asymmetric Bento rows (`7:5`, `8:4`, `5:7`) render side-by-side. |
| **Tablet** | `660px – 859px` | Authenticated shell switches to a frosted bottom tab bar; Bento grids reflow into full-width hero/anchor cards paired with 2-column metric/feature rows; About page switches to a horizontal scrollable section-jump pill bar. |
| **Mobile** | `< 660px` | Single-column editorial stack, compact `PublicTopBar` header without overflow, touch-friendly horizontal sample strip, and 2×2 KPI stat grids. |

---

## 4. Page Structure & Individual Sections

### Public Entry Flow (Unauthenticated)
1. **Overview / Landing Page ([`lib/screens/landing_screen.dart`](lib/screens/landing_screen.dart)):**
   - **Shared `PublicTopBar`:** Brand mark, `Overview`, `About`, `Credits` (opens `CreditsModal`), `Sign In`, and `Get Started`.
   - **Spacious 6:6 Split Hero:** Prominent **`Launch Weighing Studio`** primary CTA, understated **`Explore Methodology`** button, 4-cell benchmark strip, and the interactive **`CowScanSlider`** ([`lib/widgets/cow_scan_slider.dart`](lib/widgets/cow_scan_slider.dart)) before/after draggable silhouette & sticker comparison canvas.
   - **Asymmetric Bento Matrix:** `7:5` top composition (Projective Scale Calibration anchor with live `Ø 20.0 cm Field Disc` vs `Ø 4.4 cm Dataset` toggle + stacked `98.0%` DIP Lock & Bounded FIFO Queue preview) followed by an inverted `5:7` row (Masked Depth Pro 3D Cloud + 9-Keypoint Pose & MAE bars) and a full-width Studio banner.
2. **About Page — 8-Section Interactive Monograph ([`lib/screens/about_screen.dart`](lib/screens/about_screen.dart)):**
   - Features a centered sticky top **Monograph Index Ribbon** (`01`–`08`) and generous `80px` vertical breathing room between sections:
     - **`01 // Project Introduction`:** Editorial thesis + `7:5` scope anchors.
     - **`02 // Motivation & Projective Physics`:** Walk-on weighbridge/tape bottlenecks + **Interactive Cubic Scale-Error Simulator** slider (`Δr = ±0.0–4.0 px` comparing `4.4 cm` vs `20.0 cm` markers).
     - **`03 // Methodology`:** 3-pillar hybrid paradigm (Classical DIP + Deep Structural Priors + NMI/LASSO Sparsity).
     - **`04 // Technical Pipeline`:** Interactive 6-stage stepper (`01 Seg` → `02 DIP Disc` → `03 Pose-9` → `04 Depth-3D` → `05 Features` → `06 LASSO`) inspecting equations, I/O contracts, latencies, and guardrails.
     - **`05 // Feature Engineering`:** Asymmetric breakdown of `44` Pose (`8 BM + 36 KPD`), `24` 3D Point-Cloud, and expandable `34` Classical 2D DIP descriptors (`Hu Moments`, `BAS`, `Freeman Chain Codes`) + `NMI > 0` selection.
     - **`06 // Model & Evaluation`:** Animal-grouped `(batch, animal_id)` protocol + interactive benchmark switcher (`B3 Test Split`, `B4 Cross-Dataset`, `2D vs 3D Ablation`, `Predicted vs GT Keypoints`).
     - **`07 // Technology Stack`:** 3-layer vision/backend/client architecture matrix.
     - **`08 // Developer & Attribution`:** Dedicated understated **System Developer** card acknowledging **Muhammad Talal Khan**, paired with an expandable **Dataset & Literature Attribution** section and `CreditsModal` launcher.
3. **Authentication ([`lib/screens/auth_screen.dart`](lib/screens/auth_screen.dart)):**
   - Centered `420px` card with `Sign In` / `Create Account` segmented switch, show/hide password eye toggles, 4-segment `PasswordStrengthMeter`, and collapsible backend URL tester.

### Authenticated Workspace (`AdaptiveNavigationShell` in [`lib/main.dart`](lib/main.dart))
- **Herd Overview ([`lib/screens/home_screen.dart`](lib/screens/home_screen.dart)):** `7:5` Bento split pairing an `AnimatedWeightSplineChart` with 2×2 herd KPIs, ear-tag search, registration modal, and longitudinal [`AnimalDetailScreen`](lib/screens/animal_detail_screen.dart).
- **Weighing Studio ([`lib/screens/capture_screen.dart`](lib/screens/capture_screen.dart)):**
  - 4 KPI tiles + `Default Calibration` modal (`Quick Scan` or linked ear tag, default `20.0 cm`).
  - Horizontal strip of 50 unseen B3 test cattle for rapid 1-click batch testing.
  - `8:4` Bento workspace: **Active Stage** on the left + **Bounded Scrollable Live Queue (`maxHeight: 460px`)** on the right so queuing 10+ cattle never elongates the webpage.
  - **Live Per-Photo `stickerCm` Switching (`_InlineItemStickerCmBar`):** Switch any uploaded/queued/completed photo between `4.4 cm`, `20.0 cm`, or custom `cm` directly in memory (`AppState.updateQueueItemStickerCm`)—recalculating scale or weight immediately **without re-uploading**.
  - **Sequential FIFO Estimation Worker (`_drainEstimationQueue`):** Step-1 `/predict/sticker-preview` (`~0.4 s`) runs immediately; once approved, items enter `QueueStage.queuedForEstimation` and execute `/predict` strictly one-at-a-time in FIFO order with automatic retry so CPU Depth Pro passes never time out concurrently.
- **Weight Telemetry & Overlay ([`lib/screens/result_screen.dart`](lib/screens/result_screen.dart)):** Count-up kg display, ground-truth scale logger (`PATCH /api/v1/measurements/{id}`), `AI Skeleton & Silhouette | Original` switcher, and per-stage latency bars.
- **Sticker Guide ([`lib/screens/sticker_guide_screen.dart`](lib/screens/sticker_guide_screen.dart)):** Custom-painted `20.0 cm` golden disc with red `+` crosshair blueprint and rigid-backing field protocol.
- **Left Sidebar & Settings ([`lib/main.dart`](lib/main.dart), [`lib/screens/settings_screen.dart`](lib/screens/settings_screen.dart)):** Direct **Sign Out** action in the left sidebar (both expanded and collapsed icon modes), Light/Dark/System theme selector, backend URL health tester, and `CreditsModal` row.

---

## 5. Reusable UI Components

Located in [`lib/widgets/hig_widgets.dart`](lib/widgets/hig_widgets.dart) and [`lib/widgets/app_logo.dart`](lib/widgets/app_logo.dart):

- `AuroraBackground`: Spring-physics particle field + spiderweb constellation `CustomPainter`.
- `BentoTile`: Smoked-graphite container with `monoIndex`, `accentTopRule`, `recessed` well mode, and hover border elevation.
- `MonoTag`: Tabular `JetBrains Mono` pill with optional status dot.
- `HigPageHeader`, `HigSection`, `HigRow`, `HigStatCard`, `HigButton`, `HigBanner`, `HigLoadingCard`.
- `AnimatedWeightSplineChart`: Custom-painted cubic Bezier area spline with animated progression.
- `PasswordStrengthMeter`: 4-bar strength indicator with character-class checklist.
- `CreditsModal`: Reusable Developer, CC BY 4.0 Dataset, and Paper citation dialog with clipboard copy actions.

---

## 6. Dependencies

Defined in [`pubspec.yaml`](pubspec.yaml) with zero unnecessary bloat:

- `provider` — reactive `AppState` & sequential queue orchestration
- `dio` — multipart image upload & REST client (`300s` receive timeout for CPU Depth Pro)
- `image_picker` — multi-photo gallery & camera capture across Web and Android
- `shared_preferences` — persistent JWT session, server URL, default `stickerCm`, and theme mode
- `google_fonts` — `Inter` and `JetBrains Mono` typography
- `cupertino_icons` — crisp iconography

---

## 7. Running & Testing

```powershell
cd app
flutter pub get
flutter analyze
flutter test
flutter build web
```

---

## 8. Authorship & Dataset Attribution

- **System Developer:** **Muhammad Talal Khan**
- **Dataset Attribution:** *Cattle Weight Detection Model + Dataset (12k~)* (`BMGF-LivestockWeight-CV`, Batches B3 & B4), created and published by **Acme AI Ltd.** (`www.acmeai.tech`) on Kaggle (`https://www.kaggle.com/datasets/sadhliroomyprime/cattle-weight-detection-model-dataset-12k`), licensed under **Creative Commons Attribution 4.0 International (CC BY 4.0)**.
- **Methodological Reference:** G. Botazzo Rozendo, M. Dadi, A. Franco, A. Lumini, *"Cattle weight estimation using 2D side-view images and estimated depth-based 3D modeling,"* Smart Agricultural Technology, vol. 12, 101099, 2025 (`doi:10.1016/j.atech.2025.101099`).
