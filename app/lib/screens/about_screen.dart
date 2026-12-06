import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'landing_screen.dart';

class _MonographSectionMeta {
  const _MonographSectionMeta(this.code, this.shortTitle);
  final String code;
  final String shortTitle;
}

const _kSections = <_MonographSectionMeta>[
  _MonographSectionMeta('01', 'Introduction'),
  _MonographSectionMeta('02', 'Motivation'),
  _MonographSectionMeta('03', 'Methodology'),
  _MonographSectionMeta('04', 'CV Pipeline'),
  _MonographSectionMeta('05', 'Features (102)'),
  _MonographSectionMeta('06', 'Evaluation'),
  _MonographSectionMeta('07', 'Tech Stack'),
  _MonographSectionMeta('08', 'Developer & Credits'),
];

class _PipelineStageSpec {
  const _PipelineStageSpec({
    required this.code,
    required this.title,
    required this.modulePath,
    required this.latencyLabel,
    required this.summary,
    required this.formula,
    required this.inputsOutputs,
    required this.engineeringGuardrail,
  });

  final String code;
  final String title;
  final String modulePath;
  final String latencyLabel;
  final String summary;
  final String formula;
  final String inputsOutputs;
  final String engineeringGuardrail;
}

const _kPipelineStages = <_PipelineStageSpec>[
  _PipelineStageSpec(
    code: '01',
    title: 'Instance Segmentation (YOLOv8s-seg)',
    modulePath: 'pipeline/predict.py :: _segment_single_cow',
    latencyLabel: '~24 ms GPU / ~190 ms CPU',
    summary:
        'Isolates the primary side-view bovine silhouette from barn walls, fences, handlers, and ground clutter while rejecting empty or multi-animal overlapping frames.',
    formula: 'M_cow(u, v) ∈ {0, 1},   A_px = ∑ M_cow(u, v)',
    inputsOutputs:
        'Input: BGR frame (H×W×3)  →  Output: Largest connected binary mask M_cow + bounding box (x1, y1, x2, y2).',
    engineeringGuardrail:
        'Morphological hole filling and largest-component retention prevent stray fence posts from corrupting perimeter chain codes.',
  ),
  _PipelineStageSpec(
    code: '02',
    title: 'Classical DIP Sticker & Crosshair Normalization',
    modulePath: 'pipeline/sticker.py :: detect_sticker',
    latencyLabel: '~12 ms CPU',
    summary:
        'Detects the circular reference marker strictly inside the segmented cow torso to resolve projective distance ambiguity at the animal’s true depth plane.',
    formula:
        'r_px = √(A_disc / π),   s = (D_train / D_user) · (100 / 2r_px)',
    inputsOutputs:
        'Input: BGR frame + M_cow + D_user (cm)  →  Output: Sub-pixel center (c_x, c_y), radius r_px, scale factor s.',
    engineeringGuardrail:
        'Combines HSV yellow gating, per-pixel CIE LAB annulus coat-color subtraction, White Top-Hat filtering, and elliptical closing to bridge red "+" crosshairs and dark shadows.',
  ),
  _PipelineStageSpec(
    code: '03',
    title: '9-Landmark Anatomical Pose (YOLOv8s-pose)',
    modulePath: 'pipeline/pose_utils.py :: extract_pose_features',
    latencyLabel: '~22 ms GPU / ~175 ms CPU',
    summary:
        'Predicts 9 canonical anatomical keypoints across the torso (withers, back, hip, pin bone, shoulder, chest top/bottom, flank top/bottom) to measure skeletal frame proportions.',
    formula: 'd_ij = s · √((x_i − x_j)² + (y_i − y_j)²),   ∀ 1 ≤ i < j ≤ 9',
    inputsOutputs:
        'Input: Cropped/full cow ROI  →  Output: 9 named (x, y, conf) landmarks → 8 biometric lengths (BM) + 36 pairwise distances (KPD).',
    engineeringGuardrail:
        'Includes automatic geometric silhouette contour fallback when < 7 keypoints exceed confidence 0.20 on out-of-domain coat breeds.',
  ),
  _PipelineStageSpec(
    code: '04',
    title: 'Masked Monocular Depth & 3D Point Cloud',
    modulePath: 'pipeline/pointcloud.py :: process_depth_to_cleaned_cloud',
    latencyLabel: '~0.9 s GPU / ~36 s CPU',
    summary:
        'Zeroes background clutter prior to Apple Depth Pro ViT inference, back-projects foreground pixels into metric 3D camera coordinates, and strips boundary depth bleed.',
    formula:
        'X = (u − c_x)·Z / f,   Y = (v − c_y)·Z / f,   Z ≤ τ_Otsu(Z_mask)',
    inputsOutputs:
        'Input: Masked RGB cow + focal length f  →  Output: Cleaned N×3 metric point cloud P = {(X_k, Y_k, Z_k)}.',
    engineeringGuardrail:
        'Histogram Otsu z-thresholding + Statistical Outlier Removal (SOR) eliminate background halo points along legs and topline.',
  ),
  _PipelineStageSpec(
    code: '05',
    title: '2D & 3D Geometric Feature Extraction',
    modulePath: 'pipeline/features.py :: extract_2d_mask / 3d_pointcloud',
    latencyLabel: '~18 ms CPU',
    summary:
        'Synthesizes classical 2D contour/region shape descriptors with 3D volumetric hull, principal axes, and spatial distribution histograms into a unified 102-feature vector.',
    formula: 'x ∈ ℝ¹⁰² = [x_2D (34)  ‖  x_Pose (44)  ‖  x_3D (24)]',
    inputsOutputs:
        'Input: Scaled M_cow + 9 keypoints + cleaned 3D cloud  →  Output: Named 102-dimensional biometric feature dictionary.',
    engineeringGuardrail:
        'Every classical DIP descriptor is unit-tested against analytical synthetic shapes (circles, rectangles, spheres) for scale invariance.',
  ),
  _PipelineStageSpec(
    code: '06',
    title: 'NMI Filtering & L1 LASSO Weight Regression',
    modulePath: 'pipeline/regression.py :: RegressionBundle.predict_row',
    latencyLabel: '< 2 ms CPU',
    summary:
        'Selects descriptors carrying positive Normalized Mutual Information with mass, standardizes via z-score statistics, and predicts live weight (kg) via L1-penalized regression.',
    formula:
        'min_w  (1/2n)‖y − Xw‖₂² + α‖w‖₁,   subject to NMI(X_j, y) > 0',
    inputsOutputs:
        'Input: 102 raw descriptors  →  Output: 98 NMI-retained standardized features → Calibrated weight estimate (kg).',
    engineeringGuardrail:
        'Sparse L1 shrinkage suppresses collinearity among the 36 pairwise pose distances, achieving 21.80 kg cross-dataset MAE on unseen B4 cattle.',
  ),
];

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, this.isPublic = false});

  final bool isPublic;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final ScrollController _scrollController = ScrollController();
  late final List<GlobalKey> _sectionKeys = List.generate(
    _kSections.length,
    (_) => GlobalKey(),
  );

  int _activeSection = 0;
  double _pixelError = 1.5;
  int _selectedPipelineStage = 0;
  int _selectedBenchmarkTab = 0;
  bool _expandDipFormulas = false;
  bool _expandDatasetCredits = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted) return;
    int bestIdx = _activeSection;
    double bestDist = double.infinity;
    for (var i = 0; i < _sectionKeys.length; i++) {
      final ctx = _sectionKeys[i].currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        final offset = box.localToGlobal(Offset.zero).dy;
        final dist = (offset - 160.0).abs();
        if (dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }
    }
    if (bestIdx != _activeSection) {
      setState(() => _activeSection = bestIdx);
    }
  }

  void _jumpToSection(int index) {
    setState(() => _activeSection = index);
    final ctx = _sectionKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.06,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final showStickyRail = viewportW >= 1140;
    final horizontalPad = (viewportW * 0.035).clamp(18.0, 44.0);

    final monographScroll = SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(horizontalPad, 30, horizontalPad, 72),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: showStickyRail ? 1060 : 1340,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!showStickyRail) ...[
                _MobileSectionJumpBar(
                  activeIndex: _activeSection,
                  onSelect: _jumpToSection,
                ),
                const SizedBox(height: 24),
              ],

              // ============================================================
              // SECTION 01 — PROJECT INTRODUCTION
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[0],
                child: _buildSection01Introduction(c, state),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 02 — MOTIVATION & PROJECTIVE PHYSICS
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[1],
                child: _buildSection02Motivation(c),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 03 — METHODOLOGY
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[2],
                child: _buildSection03Methodology(c),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 04 — INTERACTIVE TECHNICAL PIPELINE
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[3],
                child: _buildSection04Pipeline(c),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 05 — FEATURE ENGINEERING (102 DESCRIPTORS)
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[4],
                child: _buildSection05Features(c),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 06 — MODEL & EVALUATION
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[5],
                child: _buildSection06Evaluation(c),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 07 — TECHNOLOGY STACK
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[6],
                child: _buildSection07Stack(c),
              ),
              const SizedBox(height: 56),

              // ============================================================
              // SECTION 08 — DEVELOPER & CREDITS
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[7],
                child: _buildSection08DeveloperAndCredits(context, c, state),
              ),
            ],
          ),
        ),
      ),
    );

    final contentLayout = showStickyRail
        ? Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1420),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 236,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 34, 8, 24),
                      child: _DesktopSectionIndexRail(
                        activeIndex: _activeSection,
                        onSelect: _jumpToSection,
                        onOpenCredits: () => CreditsModal.show(context),
                      ),
                    ),
                  ),
                  Expanded(child: monographScroll),
                ],
              ),
            ),
          )
        : monographScroll;

    if (!widget.isPublic) return contentLayout;

    return Scaffold(
      body: AuroraBackground(
        child: Column(
          children: [
            PublicTopBar(
              activeTab: 'about',
              onOverview: state.openLanding,
              onAbout: () {},
              onSignIn: () => state.openAuth(register: false),
              onGetStarted: () => state.openAuth(register: true),
            ),
            Expanded(child: contentLayout),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 01 // PROJECT INTRODUCTION
  // ---------------------------------------------------------------------------
  Widget _buildSection01Introduction(HigColors c, AppState state) {
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HigPageHeader(
            eyebrow: '01 // PROJECT INTRODUCTION · TECHNICAL MONOGRAPH',
            title: 'About CattleWeight',
            subtitle:
                'An optical livestock biometry system that estimates live bovine body mass (kg) from a single calibrated side-view photograph.',
            trailing: widget.isPublic
                ? HigButton(
                    label: 'Launch Weighing Studio',
                    trailingIcon: CupertinoIcons.arrow_right,
                    expand: false,
                    onPressed: () => state.openAuth(register: false),
                  )
                : MonoTag(
                    text: '6-STAGE PIPELINE · V1.0',
                    tint: c.accent,
                    dotColor: c.accent,
                  ),
          ),
          LayoutBuilder(
            builder: (ctx, cns) {
              final wide = cns.maxWidth >= 820;
              final narrative = BentoTile(
                accentTopRule: true,
                monoIndex: 'SYSTEM DEFINITION',
                title: 'Contactless Photogrammetric Livestock Weighing',
                subtitle:
                    'CattleWeight bridges classical Digital Image Processing (DIP) and modern deep structural vision to convert an ordinary smartphone or field-camera photograph into an interpretable biometric record.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rather than treating weight estimation as an opaque pixels-to-kilograms black box, the system decomposes the problem physically: segmenting the animal silhouette, anchoring metric millimeter-per-pixel scale via a circular reference disc on the animal’s flank, locating 9 skeletal landmarks, reconstructing 3D barrel relief via monocular depth estimation, and regressing over 102 explicit geometric descriptors.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 13.8,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        MonoTag(text: 'SINGLE SIDE-VIEW PHOTO'),
                        MonoTag(text: 'EXPLICIT METRIC CALIBRATION'),
                        MonoTag(text: 'INTERPRETABLE BIOMETRY'),
                        MonoTag(text: 'OFFLINE-READY BACKEND'),
                      ],
                    ),
                  ],
                ),
              );

              final anchorStack = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BentoTile(
                    recessed: true,
                    padding: const EdgeInsets.all(20),
                    monoIndex: 'EMPIRICAL SCOPE',
                    child: Row(
                      children: [
                        Expanded(
                          child: _InlineStatReadout(
                            value: '4,548',
                            unit: 'FRAMES',
                            caption: 'B3 + B4 calibrated side-view corpus',
                          ),
                        ),
                        Container(width: 1, height: 42, color: c.separator),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _InlineStatReadout(
                            value: '21.8',
                            unit: 'KG MAE',
                            caption: 'Cross-dataset unseen herd accuracy',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  BentoTile(
                    padding: const EdgeInsets.all(20),
                    monoIndex: 'DESIGN PRINCIPLE',
                    title: 'Human-Verified Scale, Automated 3D Compute',
                    subtitle:
                        'Operators confirm marker lock in ~0.4 s while heavy 3D point-cloud inference runs sequentially in a non-blocking queue.',
                    child: const SizedBox.shrink(),
                  ),
                ],
              );

              if (!wide) {
                return Column(
                  children: [
                    narrative,
                    const SizedBox(height: 16),
                    anchorStack,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 7, child: narrative),
                    const SizedBox(width: 18),
                    Expanded(flex: 5, child: anchorStack),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 02 // MOTIVATION & PROJECTIVE PHYSICS (Interactive Simulator)
  // ---------------------------------------------------------------------------
  Widget _buildSection02Motivation(HigColors c) {
    // Radius at ~3.8m typical stand-off (~8.4 px/cm):
    // 4.4 cm disc -> r ≈ 18.5 px; 10.0 cm disc -> r ≈ 42.0 px
    const r44 = 18.5;
    const r100 = 42.0;
    final err44Pct =
        ((math.pow((r44 + _pixelError) / r44, 3) - 1.0) * 100.0).abs();
    final err100Pct =
        ((math.pow((r100 + _pixelError) / r100, 3) - 1.0) * 100.0).abs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '02 // MOTIVATION & PROJECTIVE PHYSICS',
          title: 'Why Walk-On Scales Fail — and Why Scale Error Cubes',
          subtitle:
              'Routine weight monitoring governs feed rationing, veterinary dosing, growth tracking, and fair market valuation, yet physical weighing remains inaccessible on most farms.',
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 840;

            final constraintsCol = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BentoTile(
                  padding: const EdgeInsets.all(20),
                  monoIndex: 'FIELD BOTTLENECK A',
                  title: 'Capital & Logistics of Walk-On Weighbridges',
                  subtitle:
                      'Calibrated electronic livestock load-cell platforms cost \$1,500–\$4,000+, require level concretechutes, and induce handling stress and weight shrinkage when herding cattle through narrow crushes.',
                  child: const SizedBox.shrink(),
                ),
                const SizedBox(height: 14),
                BentoTile(
                  padding: const EdgeInsets.all(20),
                  monoIndex: 'FIELD BOTTLENECK B',
                  title: 'Inaccuracy & Risk of Manual Heart-Girth Tapes',
                  subtitle:
                      'Wrapping a Schaeffer tape around the thorax requires close physical restraint of kick-prone animals and routinely suffers 5–12% operator tension and posture bias.',
                  child: const SizedBox.shrink(),
                ),
              ],
            );

            final simulatorTile = BentoTile(
              accentTopRule: true,
              monoIndex: 'INTERACTIVE PHYSICS SIMULATOR',
              title: 'Projective Scale Ambiguity & Cubic Mass Sensitivity',
              subtitle:
                  'Under pinhole projection, pixel length u = f · L / Z. Without Z, size is unrecoverable. Worse, because bovine mass is proportional to 3D volume (W ∝ s³), any pixel error Δr in reference-sticker radius compounds cubically.',
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.separator),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'DRAG SIMULATED EDGE ERROR (Δr)',
                            style: HigTypography.mono(
                              color: c.secondaryLabel,
                              fontSize: 10.6,
                            ),
                          ),
                        ),
                        Text(
                          '±${_pixelError.toStringAsFixed(1)} px',
                          style: HigTypography.mono(
                            color: c.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: c.accent,
                        inactiveTrackColor: c.separator,
                        thumbColor: c.label,
                        overlayColor: c.accent.withValues(alpha: 0.12),
                      ),
                      child: Slider(
                        value: _pixelError,
                        min: 0.0,
                        max: 4.0,
                        divisions: 16,
                        onChanged: (v) => setState(() => _pixelError = v),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _CubicDriftBar(
                      label: 'Ø 4.4 cm Dataset Sticker (r ≈ 18.5 px)',
                      pct: err44Pct,
                      maxPct: 80.0,
                      tint: err44Pct > 18 ? c.red : c.amber,
                    ),
                    const SizedBox(height: 12),
                    _CubicDriftBar(
                      label: 'Ø 10.0 cm Rigid Field Disc (r ≈ 42.0 px)',
                      pct: err100Pct,
                      maxPct: 80.0,
                      tint: c.accent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'At ±${_pixelError.toStringAsFixed(1)} px contour jitter, a 10.0 cm rigid marker cuts volumetric scale drift from ${err44Pct.toStringAsFixed(1)}% down to ${err100Pct.toStringAsFixed(1)}% — motivating both our 10 cm field recommendation and our ~0.4 s Step-1 human verification gate.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 12.4,
                        height: 1.48,
                      ),
                    ),
                  ],
                ),
              ),
            );

            if (!wide) {
              return Column(
                children: [
                  constraintsCol,
                  const SizedBox(height: 16),
                  simulatorTile,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: constraintsCol),
                const SizedBox(width: 18),
                Expanded(flex: 7, child: simulatorTile),
              ],
            );
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 03 // METHODOLOGY
  // ---------------------------------------------------------------------------
  Widget _buildSection03Methodology(HigColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '03 // METHODOLOGY',
          title: 'Hybrid Classical DIP + Deep Structural Vision',
          subtitle:
              'Direct CNN regression from raw farm photos memorizes chute textures and lighting. CattleWeight enforces geometric invariance by separating segmentation, metric calibration, 3D reconstruction, and sparse linear modeling.',
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 860;
            final p1 = BentoTile(
              monoIndex: 'PILLAR I // CLASSICAL DIP',
              title: 'Deterministic Metric Calibration',
              subtitle:
                  'Color-space chrominance isolation (HSV + CIE LAB), morphological top-hat filtering, and contour circularity measure the physical sticker without neural hallucination.',
              child: const MonoTag(text: 'EXACT PIXEL-TO-CM RATIO'),
            );
            final p2 = BentoTile(
              monoIndex: 'PILLAR II // DEEP STRUCTURAL PRIORS',
              title: 'Silhouette, 9-Pt Pose & ViT Depth',
              subtitle:
                  'Pretrained and fine-tuned neural networks handle high-variance visual perception: YOLOv8s-seg masks the cow, YOLOv8s-pose locates skeletal joints, and Depth Pro recovers ribcage curvature.',
              child: const MonoTag(text: '2D + 3D ANATOMICAL GEOMETRY'),
            );
            final p3 = BentoTile(
              monoIndex: 'PILLAR III // STATISTICAL SPARSITY',
              title: 'NMI Screening + L1 LASSO',
              subtitle:
                  'Normalized Mutual Information removes uninformative descriptors before L1-penalized regression learns a compact, cross-herd generalizable linear mapping to kilograms.',
              child: const MonoTag(text: 'ZERO BACKGROUND OVERFITTING'),
            );

            if (!wide) {
              return Column(
                children: [
                  p1,
                  const SizedBox(height: 14),
                  p2,
                  const SizedBox(height: 14),
                  p3,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 4, child: p1),
                  const SizedBox(width: 16),
                  Expanded(flex: 5, child: p2),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: p3),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 04 // INTERACTIVE TECHNICAL PIPELINE
  // ---------------------------------------------------------------------------
  Widget _buildSection04Pipeline(HigColors c) {
    final stage = _kPipelineStages[_selectedPipelineStage];
    final progress = (_selectedPipelineStage + 1) / _kPipelineStages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '04 // TECHNICAL PIPELINE',
          title: 'Interactive 6-Stage Computer Vision & ML Architecture',
          subtitle:
              'Select any pipeline stage below to inspect its mathematical operator, tensor contract, latency profile, and production failure-mode guardrails.',
        ),
        const SizedBox(height: 20),

        // Interactive Stage Progression Stepper
        BentoTile(
          recessed: true,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _kPipelineStages.length; i++) ...[
                      _StageStepButton(
                        code: _kPipelineStages[i].code,
                        label: _kPipelineStages[i].title.split(' (').first,
                        active: _selectedPipelineStage == i,
                        passed: i <= _selectedPipelineStage,
                        onTap: () =>
                            setState(() => _selectedPipelineStage = i),
                      ),
                      if (i < _kPipelineStages.length - 1)
                        Container(
                          width: 22,
                          height: 1.5,
                          color: i < _selectedPipelineStage
                              ? c.accent
                              : c.separator,
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 4,
                  color: c.cardSolid,
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    widthFactor: progress,
                    child: Container(color: c.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Active Stage Detail Inspector (Asymmetric 7 : 5 Split)
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: BentoTile(
            key: ValueKey('stage-${stage.code}'),
            accentTopRule: true,
            monoIndex: 'STAGE ${stage.code} // ${stage.modulePath}',
            title: stage.title,
            subtitle: stage.summary,
            trailing: MonoTag(
              text: stage.latencyLabel,
              tint: c.accent,
            ),
            child: LayoutBuilder(
              builder: (ctx, cns) {
                final wide = cns.maxWidth >= 760;
                final mathBox = Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.separator),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FORMULATION & OPERATOR',
                        style: HigTypography.mono(
                          color: c.tertiaryLabel,
                          fontSize: 10.2,
                          letterSpacing: 0.75,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        stage.formula,
                        style: HigTypography.mono(
                          color: c.cyan,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        stage.inputsOutputs,
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12.6,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                );

                final guardrailBox = Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.separator),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PRODUCTION RELIABILITY GUARDRAIL',
                        style: HigTypography.mono(
                          color: c.amber,
                          fontSize: 10.2,
                          letterSpacing: 0.75,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        stage.engineeringGuardrail,
                        style: TextStyle(
                          color: c.label,
                          fontSize: 12.8,
                          height: 1.48,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => setState(
                            () => _selectedPipelineStage =
                                (_selectedPipelineStage + 1) %
                                _kPipelineStages.length,
                          ),
                          icon: Icon(
                            CupertinoIcons.arrow_right_circle,
                            size: 15,
                            color: c.accent,
                          ),
                          label: Text(
                            'Next Stage (${_kPipelineStages[(_selectedPipelineStage + 1) % _kPipelineStages.length].code})',
                            style: HigTypography.mono(
                              color: c.accent,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );

                if (!wide) {
                  return Column(
                    children: [
                      mathBox,
                      const SizedBox(height: 12),
                      guardrailBox,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: mathBox),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: guardrailBox),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 05 // FEATURE ENGINEERING (102 DESCRIPTORS)
  // ---------------------------------------------------------------------------
  Widget _buildSection05Features(HigColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '05 // FEATURE ENGINEERING',
          title: '102 Multi-Modal Anatomical, Contour & Volumetric Descriptors',
          subtitle:
              'Every cattle frame is mapped into 102 physically grounded measurements across three geometric families before NMI screening retains 98 active predictors.',
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 840;

            final poseTile = BentoTile(
              monoIndex: 'FAMILY A // 44 SKELETAL POSE FEATURES',
              title: '8 Canonical Biometrics (BM1–BM8) + 36 Pairwise KPDs',
              subtitle:
                  'Computed from the 9 anatomical landmarks after scaling pixel coordinates by the sticker normalization factor s.',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  MonoTag(text: 'WITHERS HEIGHT'),
                  MonoTag(text: 'HIP HEIGHT'),
                  MonoTag(text: 'BODY LENGTH (SHOULDER→PIN)'),
                  MonoTag(text: 'HEART GIRTH PROXY'),
                  MonoTag(text: 'FLANK DEPTH'),
                  MonoTag(text: 'TOPLINE SPANS'),
                  MonoTag(text: '36 PAIRWISE EUCLIDEAN KPDs'),
                ],
              ),
            );

            final cloudTile = BentoTile(
              monoIndex: 'FAMILY B // 24 VOLUMETRIC 3D FEATURES',
              title: 'Point-Cloud Hull, PCA Axes & SDCPC',
              subtitle:
                  'Captures barrel thickness and ribcage roundness invisible to 2D side silhouettes.',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  MonoTag(text: '3D CONVEX HULL VOLUME'),
                  MonoTag(text: '3D SURFACE AREA'),
                  MonoTag(text: 'OBB VOLUME'),
                  MonoTag(text: 'PCA λ₁, λ₂, λ₃'),
                  MonoTag(text: 'SPHERICITY & PLANARITY'),
                  MonoTag(text: 'SDCPC POLAR HISTOGRAMS'),
                ],
              ),
            );

            if (!wide) {
              return Column(
                children: [
                  poseTile,
                  const SizedBox(height: 16),
                  cloudTile,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 7, child: poseTile),
                  const SizedBox(width: 18),
                  Expanded(flex: 5, child: cloudTile),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        // Expandable 2D Classical DIP Descriptors + NMI Gate
        BentoTile(
          monoIndex: 'FAMILY C // 34 CLASSICAL 2D DIP DESCRIPTORS + NMI SELECTION',
          title: 'Region Moments, Boundary Signatures & Chain Codes',
          subtitle:
              'Scale-normalized region geometry combined with rotation-invariant boundary descriptors, screened via Normalized Mutual Information (NMI > 0 → 98/102 retained).',
          trailing: TextButton.icon(
            onPressed: () =>
                setState(() => _expandDipFormulas = !_expandDipFormulas),
            icon: Icon(
              _expandDipFormulas
                  ? CupertinoIcons.chevron_up
                  : CupertinoIcons.chevron_down,
              size: 14,
              color: c.accent,
            ),
            label: Text(
              _expandDipFormulas ? 'Collapse Specs' : 'Expand 34 Descriptors',
              style: HigTypography.mono(color: c.accent, fontSize: 10.8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  MonoTag(text: 'SCALED AREA & PERIMETER'),
                  MonoTag(text: 'MAJOR / MINOR ELLIPSE AXES'),
                  MonoTag(text: 'ECCENTRICITY & SOLIDITY'),
                  MonoTag(text: '7 HU INVARIANT MOMENTS'),
                  MonoTag(text: 'CENTROID DISTANCE SIGNATURE'),
                  MonoTag(text: 'BEAM ANGLE STATISTICS (BAS)'),
                  MonoTag(text: '8-DIR FREEMAN CHAIN CODES'),
                ],
              ),
              if (_expandDipFormulas) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.separator),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CLASSICAL DIP DESCRIPTOR BREAKDOWN (backend/src/cattle_weight/pipeline/features.py)',
                        style: HigTypography.mono(
                          color: c.accent,
                          fontSize: 10.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '• Region & Convex Geometry (11): Scaled area (s²·A), perimeter (s·P), convex hull area & perimeter, solidity (A/A_hull), extent, equivalent diameter, fitted-ellipse major/minor axis lengths, eccentricity, and circularity (4πA/P²).\n'
                        '• Hu Moment Invariants (7): Log-transformed central normalized moments η_pq capturing mass distribution symmetry across torso vs. legs.\n'
                        '• Centroid Distance & Beam Angle Statistics (8): Mean, standard deviation, skewness, and kurtosis of radial contour distances r(t) and boundary curvature beam angles θ(t).\n'
                        '• 8-Directional Freeman Chain Code Histogram (8): Normalized directional step frequencies along the outer cow contour.',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12.6,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 06 // MODEL & EVALUATION
  // ---------------------------------------------------------------------------
  Widget _buildSection06Evaluation(HigColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '06 // MODEL & EVALUATION',
          title: 'Animal-Grouped Validation & Cross-Dataset Benchmarks',
          subtitle:
              'Evaluated on 4,548 side-view cattle photographs (2,603 B3 + 1,945 B4) using a strict animal-grouped 70 / 15 / 15 split by (batch, animal_id) to guarantee zero identity leakage.',
        ),
        const SizedBox(height: 20),

        // 4 KPI Summary Strip
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 760;
            final cards = [
              HigStatCard(
                icon: CupertinoIcons.chart_bar_alt_fill,
                tint: c.accent,
                label: 'Best B3 Test MAE',
                value: '21.56',
                unit: 'kg',
                caption: 'Random Forest (14.63% MAPE)',
              ),
              HigStatCard(
                icon: CupertinoIcons.arrow_branch,
                tint: c.cyan,
                label: 'Cross-Set B4 MAE',
                value: '21.80',
                unit: 'kg',
                caption: 'LASSO (beats 24.56 kg paper)',
              ),
              HigStatCard(
                icon: CupertinoIcons.scope,
                tint: c.amber,
                label: 'Unseen Marker Lock',
                value: '98.0%',
                caption: '49 / 50 B3 test cattle',
              ),
              HigStatCard(
                icon: CupertinoIcons.person_crop_square,
                tint: c.indigo,
                label: 'Pose vs GT Delta',
                value: '0.26',
                unit: 'kg',
                caption: '21.56 vs 21.30 kg GT pose',
              ),
            ];
            if (wide) {
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i < cards.length - 1) const SizedBox(width: 14),
                  ],
                ],
              );
            }
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[1]),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: cards[2]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[3]),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        // Interactive Benchmark Regime Explorer
        BentoTile(
          accentTopRule: true,
          monoIndex: 'EMPIRICAL BENCHMARK EXPLORER // LOWER MAE IS BETTER',
          title: 'Comparative Performance Across Regimes & Ablations',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _TabChip(
                    label: 'B3 Test Split',
                    active: _selectedBenchmarkTab == 0,
                    onTap: () => setState(() => _selectedBenchmarkTab = 0),
                  ),
                  _TabChip(
                    label: 'B4 Cross-Dataset',
                    active: _selectedBenchmarkTab == 1,
                    onTap: () => setState(() => _selectedBenchmarkTab = 1),
                  ),
                  _TabChip(
                    label: '2D vs 3D Depth Ablation',
                    active: _selectedBenchmarkTab == 2,
                    onTap: () => setState(() => _selectedBenchmarkTab = 2),
                  ),
                  _TabChip(
                    label: 'Predicted vs GT Keypoints',
                    active: _selectedBenchmarkTab == 3,
                    onTap: () => setState(() => _selectedBenchmarkTab = 3),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ..._buildBenchmarkRowsForTab(_selectedBenchmarkTab, c),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildBenchmarkRowsForTab(int tab, HigColors c) {
    switch (tab) {
      case 0:
        return [
          _MetricBarRow(
            model: 'Random Forest (2D + 3D + Pose, 98 NMI features)',
            maeKg: 21.56,
            note: '14.63% MAPE · Best within-distribution B3 accuracy',
            primary: true,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'OLS Linear Regression (NMI-filtered)',
            maeKg: 22.35,
            note: '15.05% MAPE · Unregularized baseline',
            primary: false,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'LASSO Regression (Deployed Production Bundle)',
            maeKg: 24.27,
            note: '16.51% MAPE · Sparse L1 model chosen for cross-herd stability',
            primary: true,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'Botazzo Rozendo et al. (2025) — Reference Paper Best B3',
            maeKg: 25.45,
            note: 'Published B3 benchmark baseline',
            primary: false,
          ),
        ];
      case 1:
        return [
          _MetricBarRow(
            model: 'LASSO Regression — Unseen B4 Herd (Outliers Removed)',
            maeKg: 21.80,
            note: '13.91% MAPE · Trained strictly on B3, zero B4 fine-tuning',
            primary: true,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'LASSO Regression — Unseen B4 Herd (All Frames Included)',
            maeKg: 21.96,
            note: '14.03% MAPE · Strong cross-camera / cross-farm transfer',
            primary: true,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'Botazzo Rozendo et al. (2025) — Reference Paper B4',
            maeKg: 24.56,
            note: 'Published cross-dataset benchmark baseline',
            primary: false,
          ),
        ];
      case 2:
        return [
          _MetricBarRow(
            model: 'Random Forest — Full 2D + 3D Point Cloud (102 features)',
            maeKg: 21.56,
            note: 'Adding 24 Depth Pro 3D features reduces RF MAE by 0.89 kg',
            primary: true,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'Random Forest — 2D Silhouette + Pose Only (78 features)',
            maeKg: 22.45,
            note: 'Without monocular 3D point-cloud descriptors',
            primary: false,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'LASSO — Full 2D + 3D Point Cloud',
            maeKg: 24.27,
            note: '0.53 kg improvement over 2D-only LASSO (24.80 kg)',
            primary: true,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'LASSO — 2D Silhouette + Pose Only',
            maeKg: 24.80,
            note: '2D-only linear ablation',
            primary: false,
          ),
        ];
      default:
        return [
          _MetricBarRow(
            model: 'Human Ground-Truth Keypoints (Upper-Bound Oracle)',
            maeKg: 21.30,
            note: 'Manual anatomical annotations on B3 test split',
            primary: false,
          ),
          const SizedBox(height: 14),
          _MetricBarRow(
            model: 'YOLOv8s-pose Predicted Keypoints (Automated Pipeline)',
            maeKg: 21.56,
            note: 'Only 0.26 kg MAE gap · 0.996–1.000 landmark confidence',
            primary: true,
          ),
        ];
    }
  }

  // ---------------------------------------------------------------------------
  // 07 // TECHNOLOGY STACK
  // ---------------------------------------------------------------------------
  Widget _buildSection07Stack(HigColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '07 // TECHNOLOGY STACK',
          title: 'End-to-End Engineering Architecture',
          subtitle:
              'Single-source-of-truth Python vision package shared identically between Kaggle GPU training notebooks and the FastAPI inference server, paired with a unified Flutter Web & Android client.',
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 840;
            final visionTile = BentoTile(
              monoIndex: 'LAYER 01 // COMPUTER VISION & ML',
              title: 'DIP, Neural Perception & Statistical Learning',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  MonoTag(text: 'PYTHON 3.11+'),
                  MonoTag(text: 'OPENCV (CV2)'),
                  MonoTag(text: 'NUMPY & SCIPY'),
                  MonoTag(text: 'PYTORCH'),
                  MonoTag(text: 'ULTRALYTICS YOLOV8-SEG'),
                  MonoTag(text: 'ULTRALYTICS YOLOV8-POSE'),
                  MonoTag(text: 'APPLE DEPTH PRO (HF)'),
                  MonoTag(text: 'SCIKIT-LEARN (NMI + LASSOCV)'),
                ],
              ),
            );

            final serviceTile = BentoTile(
              monoIndex: 'LAYER 02 // API & PERSISTENCE',
              title: 'Asynchronous Backend & Herd Store',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  MonoTag(text: 'FASTAPI (/API/V1)'),
                  MonoTag(text: 'SQLMODEL ORM'),
                  MonoTag(text: 'POSTGRESQL 16 / SQLITE'),
                  MonoTag(text: 'BCRYPT + PYJWT AUTH'),
                  MonoTag(text: 'THREAD-SAFE MODEL LOCKS'),
                  MonoTag(text: 'PYTEST (32 TESTS) + RUFF'),
                ],
              ),
            );

            final clientTile = BentoTile(
              monoIndex: 'LAYER 03 // CLIENT INTERFACE',
              title: 'Unified Flutter Web & Mobile Studio',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  MonoTag(text: 'FLUTTER 3 (WEB & ANDROID)'),
                  MonoTag(text: 'PROVIDER STATE ENGINE'),
                  MonoTag(text: 'SEQUENTIAL FIFO QUEUE'),
                  MonoTag(text: 'CUSTOMPAINTER TELEMETRY'),
                  MonoTag(text: 'DIO MULTIPART CLIENT'),
                  MonoTag(text: 'INTER + JETBRAINS MONO'),
                ],
              ),
            );

            if (!wide) {
              return Column(
                children: [
                  visionTile,
                  const SizedBox(height: 14),
                  serviceTile,
                  const SizedBox(height: 14),
                  clientTile,
                ],
              );
            }
            return Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 7, child: visionTile),
                      const SizedBox(width: 18),
                      Expanded(flex: 5, child: serviceTile),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                clientTile,
              ],
            );
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 08 // DEVELOPER & CREDITS (Understated Developer + Accurate Dataset Credits)
  // ---------------------------------------------------------------------------
  Widget _buildSection08DeveloperAndCredits(
    BuildContext context,
    HigColors c,
    AppState state,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: '08 // DEVELOPER & ATTRIBUTION',
          title: 'Project Authorship & Data Attribution',
          subtitle:
              'Academic engineering authorship and open-access dataset / methodological acknowledgments.',
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 820;

            // Dedicated, understated Developer card
            final developerCard = BentoTile(
              accentTopRule: true,
              monoIndex: 'SYSTEM DEVELOPER',
              title: 'Muhammad Talal Khan',
              subtitle:
                  'Designed and engineered the complete CattleWeight platform: classical DIP reference-sticker calibration, YOLOv8 segmentation & 9-keypoint pose pipelines, Apple Depth Pro 3D point-cloud integration, FastAPI backend, and cross-platform Flutter application.',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.separator),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.chevron_left_slash_chevron_right,
                      size: 16,
                      color: c.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Digital Image Processing & Computer Vision Engineering Project',
                        style: HigTypography.mono(
                          color: c.secondaryLabel,
                          fontSize: 10.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

            // Subtle Dataset & Paper Credits Card (Expandable + Modal Button)
            final creditsCard = BentoTile(
              recessed: true,
              monoIndex: 'DATASET & LITERATURE CREDITS',
              title: 'External Data & Methodological Sources',
              subtitle:
                  'Trained and evaluated on the open-access BMGF-LivestockWeight-CV dataset published by Acme AI Ltd. (CC BY 4.0), building on the 2D/3D biometric framework of Botazzo Rozendo et al. (2025).',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      HigButton(
                        label: _expandDatasetCredits
                            ? 'Hide Attribution Details'
                            : 'Expand Attribution & License',
                        icon: _expandDatasetCredits
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        secondary: true,
                        expand: false,
                        height: 38,
                        onPressed: () => setState(
                          () => _expandDatasetCredits = !_expandDatasetCredits,
                        ),
                      ),
                      HigButton(
                        label: 'Credits & Citations Modal',
                        icon: CupertinoIcons.doc_text,
                        secondary: true,
                        expand: false,
                        height: 38,
                        onPressed: () => CreditsModal.show(context),
                      ),
                    ],
                  ),
                  if (_expandDatasetCredits) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.cardSolid,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: c.separator),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DATASET · CC BY 4.0',
                            style: HigTypography.mono(
                              color: c.accent,
                              fontSize: 10.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            'Cattle Weight Detection Model + Dataset (12k~) (BMGF-LivestockWeight-CV, Batches B3 & B4).\n'
                            'Creator & Publisher: Acme AI Ltd. (www.acmeai.tech), hosted on Kaggle (sadhliroomyprime).\n'
                            'URL: ${CreditsModal.datasetUrl}\n'
                            'License: Creative Commons Attribution 4.0 International (CC BY 4.0).',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 12.2,
                              height: 1.48,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () async {
                                await Clipboard.setData(
                                  const ClipboardData(
                                    text: CreditsModal.datasetUrl,
                                  ),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Kaggle dataset URL copied to clipboard.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: Icon(
                                CupertinoIcons.doc_on_doc,
                                size: 13,
                                color: c.accent,
                              ),
                              label: Text(
                                'Copy Kaggle Dataset Link',
                                style: HigTypography.mono(
                                  color: c.accent,
                                  fontSize: 10.8,
                                ),
                              ),
                            ),
                          ),
                          Divider(height: 18, color: c.separator),
                          Text(
                            'METHODOLOGICAL CITATION',
                            style: HigTypography.mono(
                              color: c.tertiaryLabel,
                              fontSize: 10.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            CreditsModal.paperCitation,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 12.0,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );

            if (!wide) {
              return Column(
                children: [
                  developerCard,
                  const SizedBox(height: 16),
                  creditsCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: developerCard),
                const SizedBox(width: 18),
                Expanded(flex: 6, child: creditsCard),
              ],
            );
          },
        ),
        if (widget.isPublic) ...[
          const SizedBox(height: 28),
          BentoTile(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Text(
                  'Ready to inspect live cattle frames and test the 6-stage pipeline?',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Wrap(
                  spacing: 10,
                  children: [
                    HigButton(
                      label: 'Back to Overview',
                      secondary: true,
                      expand: false,
                      onPressed: state.openLanding,
                    ),
                    HigButton(
                      label: 'Launch Weighing Studio',
                      trailingIcon: CupertinoIcons.arrow_right,
                      expand: false,
                      onPressed: () => state.openAuth(register: false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DesktopSectionIndexRail extends StatelessWidget {
  const _DesktopSectionIndexRail({
    required this.activeIndex,
    required this.onSelect,
    required this.onOpenCredits,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpenCredits;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.separator),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'MONOGRAPH INDEX',
            style: HigTypography.mono(
              color: c.tertiaryLabel,
              fontSize: 10.2,
              letterSpacing: 0.85,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _kSections.length; i++) ...[
            _RailIndexItem(
              code: _kSections[i].code,
              title: _kSections[i].shortTitle,
              active: activeIndex == i,
              onTap: () => onSelect(i),
            ),
            if (i < _kSections.length - 1) const SizedBox(height: 3),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: c.separator),
          const SizedBox(height: 10),
          TextButton.icon(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
            onPressed: onOpenCredits,
            icon: Icon(
              CupertinoIcons.doc_text,
              size: 13.5,
              color: c.secondaryLabel,
            ),
            label: Text(
              'Credits & CC BY 4.0',
              style: HigTypography.mono(
                color: c.secondaryLabel,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailIndexItem extends StatelessWidget {
  const _RailIndexItem({
    required this.code,
    required this.title,
    required this.active,
    required this.onTap,
  });

  final String code;
  final String title;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: active ? c.accentSubtle : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border(
              left: BorderSide(
                color: active ? c.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            children: [
              Text(
                code,
                style: HigTypography.mono(
                  color: active ? c.accent : c.tertiaryLabel,
                  fontSize: 10.6,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? c.label : c.secondaryLabel,
                    fontSize: 12.8,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileSectionJumpBar extends StatelessWidget {
  const _MobileSectionJumpBar({
    required this.activeIndex,
    required this.onSelect,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _kSections.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final active = i == activeIndex;
          return GestureDetector(
            onTap: () => onSelect(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: active ? c.accentSubtle : c.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: active ? c.accent : c.separator,
                ),
              ),
              child: Text(
                '${_kSections[i].code} · ${_kSections[i].shortTitle}',
                style: HigTypography.mono(
                  color: active ? c.accent : c.secondaryLabel,
                  fontSize: 10.8,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.code,
    required this.title,
    required this.subtitle,
  });

  final String code;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              code,
              style: HigTypography.mono(
                color: c.accent,
                fontSize: 11,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: Container(height: 1, color: c.separator)),
          ],
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.75,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Text(
            subtitle,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14.2,
              height: 1.52,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineStatReadout extends StatelessWidget {
  const _InlineStatReadout({
    required this.value,
    required this.unit,
    required this.caption,
  });

  final String value;
  final String unit;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                color: c.label,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.0,
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HigTypography.mono(color: c.accent, fontSize: 10.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          style: TextStyle(color: c.secondaryLabel, fontSize: 12),
        ),
      ],
    );
  }
}

class _CubicDriftBar extends StatelessWidget {
  const _CubicDriftBar({
    required this.label,
    required this.pct,
    required this.maxPct,
    required this.tint,
  });

  final String label;
  final double pct;
  final double maxPct;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final frac = (pct / maxPct).clamp(0.02, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.label,
                  fontSize: 12.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '+${pct.toStringAsFixed(1)}% vol/mass drift',
              style: HigTypography.mono(
                color: tint,
                fontSize: 11.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 7,
            color: c.cardSolid,
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 180),
              widthFactor: frac,
              child: Container(color: tint),
            ),
          ),
        ),
      ],
    );
  }
}

class _StageStepButton extends StatelessWidget {
  const _StageStepButton({
    required this.code,
    required this.label,
    required this.active,
    required this.passed,
    required this.onTap,
  });

  final String code;
  final String label;
  final bool active;
  final bool passed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: active ? c.accentSubtle : c.cardSolid,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active
                  ? c.accent
                  : (passed
                        ? c.accent.withValues(alpha: 0.35)
                        : c.separator),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                code,
                style: HigTypography.mono(
                  color: active ? c.accent : c.tertiaryLabel,
                  fontSize: 10.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: active ? c.label : c.secondaryLabel,
                  fontSize: 12.4,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: active ? c.accentSubtle : c.surfaceWell,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? c.accent : c.separator,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? c.accent : c.secondaryLabel,
              fontSize: 12.6,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricBarRow extends StatelessWidget {
  const _MetricBarRow({
    required this.model,
    required this.maeKg,
    required this.note,
    required this.primary,
  });

  final String model;
  final double maeKg;
  final String note;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final frac = (maeKg / 28.0).clamp(0.15, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: primary ? c.accent.withValues(alpha: 0.35) : c.separator,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  model,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.4,
                    fontWeight: primary ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${maeKg.toStringAsFixed(2)} kg MAE',
                style: HigTypography.mono(
                  color: primary ? c.accent : c.secondaryLabel,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Container(
              height: 6,
              color: c.cardSolid,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: frac),
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                builder: (_, val, _) => FractionallySizedBox(
                  widthFactor: val,
                  child: Container(
                    color: primary ? c.accent : c.indigo,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            style: TextStyle(color: c.secondaryLabel, fontSize: 11.8),
          ),
        ],
      ),
    );
  }
}
