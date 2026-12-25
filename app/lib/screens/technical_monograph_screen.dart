import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/cattle_3d_stage.dart';
import '../widgets/hig_widgets.dart';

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
  _MonographSectionMeta('05', 'Features'),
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
    code: 'Step 1',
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
    code: 'Step 2',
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
    code: 'Step 3',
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
    code: 'Step 4',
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
    code: 'Step 5',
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
    code: 'Step 6',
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

class TechnicalMonographScreen extends StatefulWidget {
  const TechnicalMonographScreen({
    super.key,
    this.isPublic = false,
    this.onClose,
  });

  final bool isPublic;
  final VoidCallback? onClose;

  @override
  State<TechnicalMonographScreen> createState() =>
      _TechnicalMonographScreenState();
}

class _TechnicalMonographScreenState extends State<TechnicalMonographScreen> {
  final ScrollController _scrollController = ScrollController();
  late final List<GlobalKey> _sectionKeys = List.generate(
    _kSections.length,
    (_) => GlobalKey(),
  );
  late final List<GlobalKey> _pillKeys = List.generate(
    _kSections.length,
    (_) => GlobalKey(),
  );

  int _activeSection = 0;
  double _pixelError = 1.5;
  int _selectedPipelineStage = 0;
  int _selectedBenchmarkTab = 0;
  bool _expandDipFormulas = false;
  bool _expandDatasetCredits = false;
  bool _copiedLink = false;

  Future<void> _copyResearchUrl() async {
    await Clipboard.setData(
      const ClipboardData(text: AppState.hostedResearchUrl),
    );
    if (!mounted) return;
    setState(() => _copiedLink = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Copied https://kilomoo.vercel.app/research to clipboard.',
        ),
      ),
    );
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedLink = false);
    });
  }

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
        final dist = (offset - 180.0).abs();
        if (dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }
    }
    if (bestIdx != _activeSection) {
      setState(() => _activeSection = bestIdx);
      _ensureActivePillVisible(bestIdx);
    }
  }

  void _ensureActivePillVisible(int index) {
    final pillCtx = _pillKeys[index].currentContext;
    if (pillCtx != null) {
      Scrollable.ensureVisible(
        pillCtx,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
    }
  }

  void _jumpToSection(int index) {
    setState(() => _activeSection = index);
    _ensureActivePillVisible(index);
    final ctx = _sectionKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.05,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final horizontalPad = (viewportW * 0.045).clamp(16.0, 56.0);

    // Clean, centered sticky top horizontal section ribbon (replaces the off-place left side box!)
    final stickySectionRibbon = ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: c.canvas.withValues(alpha: 0.88),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
            padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _kSections.length; i++) ...[
                      KeyedSubtree(
                        key: _pillKeys[i],
                        child: _TopIndexPill(
                          title: _kSections[i].shortTitle,
                          active: _activeSection == i,
                          onTap: () => _jumpToSection(i),
                        ),
                      ),
                      if (i < _kSections.length - 1) const SizedBox(width: 18),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final monographScroll = SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(horizontalPad, 48, horizontalPad, 96),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ============================================================
              // SECTION 01 — PROJECT INTRODUCTION
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[0],
                child: _buildSection01Introduction(c, state),
              ),
              const SizedBox(height: 80),

              // ============================================================
              // SECTION 02 — MOTIVATION & PROJECTIVE PHYSICS
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[1],
                child: _buildSection02Motivation(c),
              ),
              const SizedBox(height: 80),

              // ============================================================
              // SECTION 03 — METHODOLOGY
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[2],
                child: _buildSection03Methodology(c),
              ),
              const SizedBox(height: 80),

              // ============================================================
              // SECTION 04 — INTERACTIVE TECHNICAL PIPELINE
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[3],
                child: _buildSection04Pipeline(c),
              ),
              const SizedBox(height: 80),

              // ============================================================
              // SECTION 05 — FEATURE ENGINEERING (102 DESCRIPTORS)
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[4],
                child: _buildSection05Features(c),
              ),
              const SizedBox(height: 80),

              // ============================================================
              // SECTION 06 — MODEL & EVALUATION
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[5],
                child: _buildSection06Evaluation(c),
              ),
              const SizedBox(height: 80),

              // ============================================================
              // SECTION 07 — TECHNOLOGY STACK
              // ============================================================
              KeyedSubtree(
                key: _sectionKeys[6],
                child: _buildSection07Stack(c),
              ),
              const SizedBox(height: 80),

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

    final topResearchBar = ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: c.isDark
                ? const Color(0xFF141923).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.78),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed:
                            widget.onClose ?? state.closeResearchMonograph,
                        icon: Icon(
                          CupertinoIcons.arrow_left,
                          size: 16,
                          color: c.accent,
                        ),
                        label: Text(
                          widget.onClose != null
                              ? 'Back to App'
                              : 'Back to 3D Showcase',
                          style: TextStyle(
                            color: c.accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (viewportW >= 540) ...[
                        Text(
                          'Technical & Research Monograph',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      AppleGlassCapsule(
                        label: _copiedLink ? 'Link Copied' : 'Copy Research Link',
                        icon: _copiedLink
                            ? CupertinoIcons.checkmark_alt
                            : CupertinoIcons.link,
                        compact: true,
                        onTap: _copyResearchUrl,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final contentColumn = Column(
      children: [
        stickySectionRibbon,
        // Subtle 2px reading-depth progress bar across the 8 monograph sections
        SizedBox(
          height: 2.2,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _scrollController,
            builder: (context, _) {
              var p = 0.04;
              if (_scrollController.hasClients) {
                final pos = _scrollController.position;
                if (pos.hasContentDimensions && pos.maxScrollExtent > 1.0) {
                  p = (pos.pixels / pos.maxScrollExtent).clamp(0.04, 1.0);
                }
              }
              return FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: p,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [c.accent, const Color(0xFF38BDF8)],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(child: monographScroll),
      ],
    );

    return Scaffold(
      body: AuroraBackground(
        calmMode: true,
        scrollController: _scrollController,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                topResearchBar,
                Expanded(child: contentColumn),
              ],
            ),
            if (state.isAuthenticated && widget.onClose == null)
              FloatingBackToDashboardPill(onPressed: state.openDashboard),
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
            title: 'Technical & Research Monograph',
            subtitle:
                'How KiloMoo estimates live cattle weight from a single side photograph using reference-sticker calibration, body landmarks, and 3D depth modeling.',
            trailing: widget.isPublic
                ? HigButton(
                    label: 'Start Weighing Now',
                    trailingIcon: CupertinoIcons.arrow_right,
                    expand: false,
                    onPressed: () => state.openAuth(register: false),
                  )
                : null,
          ),
          LayoutBuilder(
            builder: (ctx, cns) {
              final wide = cns.maxWidth >= 840;
              final narrative = BentoTile(
                monoIndex: 'Overview',
                title: 'Contactless Photogrammetric Livestock Weighing',
                subtitle:
                    'KiloMoo bridges classical Digital Image Processing (DIP) and modern deep structural vision to convert an ordinary smartphone or camera photograph into an accurate weight record.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rather than treating weight estimation as an opaque pixels-to-kilograms black box, the system decomposes the problem physically: segmenting the animal silhouette, anchoring millimeter-per-pixel scale via a rigid 20 cm circular reference disc on the flank, locating 9 skeletal landmarks, reconstructing 3D barrel curvature via monocular depth estimation, and regressing over 102 explicit geometric descriptors.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 15.8,
                        height: 1.65,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        MonoTag(text: 'Single side-view photo'),
                        MonoTag(text: '20 cm metric calibration'),
                        MonoTag(text: 'Interpretable biometry'),
                        MonoTag(text: 'Offline-ready backend'),
                      ],
                    ),
                  ],
                ),
              );

              final anchorStack = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Tilt3DCard(
                    maxTiltDeg: 2.0,
                    borderRadius: 16,
                    child: BentoTile(
                      recessed: true,
                      monoIndex: 'EMPIRICAL SCOPE',
                      child: Row(
                        children: [
                          const Expanded(
                            child: _InlineStatReadout(
                              value: '4,548',
                              unit: 'FRAMES',
                              caption: 'B3 + B4 calibrated corpus',
                            ),
                          ),
                          Container(width: 1, height: 52, color: c.separator),
                          const SizedBox(width: 20),
                          const Expanded(
                            child: _InlineStatReadout(
                              value: '21.8',
                              unit: 'KG MAE',
                              caption: 'Cross-herd accuracy',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Tilt3DCard(
                    maxTiltDeg: 2.0,
                    borderRadius: 16,
                    child: BentoTile(
                      monoIndex: 'DESIGN PRINCIPLE',
                      title: 'Human-Verified Scale, Automated 3D Compute',
                      subtitle:
                          'Operators confirm marker lock in ~0.4 s while heavy 3D point-cloud inference runs sequentially in a bounded FIFO queue.',
                      child: SizedBox.shrink(),
                    ),
                  ),
                ],
              );

              if (!wide) {
                return Column(
                  children: [
                    narrative,
                    const SizedBox(height: 24),
                    anchorStack,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 7, child: narrative),
                    const SizedBox(width: 26),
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
  // 02 // MOTIVATION & PROJECTIVE PHYSICS (Interactive 20 cm vs 4.4 cm Simulator)
  // ---------------------------------------------------------------------------
  Widget _buildSection02Motivation(HigColors c) {
    // At ~3.8m typical stand-off (~8.4 px/cm):
    // 4.4 cm disc -> r ≈ 18.5 px; 20.0 cm disc -> r ≈ 84.0 px
    const r44 = 18.5;
    const r200 = 84.0;
    final err44Pct =
        ((math.pow((r44 + _pixelError) / r44, 3) - 1.0) * 100.0).abs();
    final err200Pct =
        ((math.pow((r200 + _pixelError) / r200, 3) - 1.0) * 100.0).abs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeading(
          code: 'Motivation & Projective Physics',
          title: 'Why Walk-On Scales Fail — and Why Scale Error Cubes',
          subtitle:
              'Routine weight monitoring governs feed rationing, veterinary dosing, growth tracking, and fair market pricing, yet physical weighing remains costly and stressful.',
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 860;

            final constraintsCol = const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BentoTile(
                  title: 'Capital & Logistics of Walk-On Weighbridges',
                  subtitle:
                      'Calibrated electronic livestock load-cell platforms cost \$1,500–\$4,000+, require level concrete chutes, and induce handling stress and weight shrinkage.',
                  child: SizedBox.shrink(),
                ),
                SizedBox(height: 22),
                BentoTile(
                  title: 'Inaccuracy & Risk of Heart-Girth Tapes',
                  subtitle:
                      'Wrapping a tape around the thorax requires close restraint of heavy animals and routinely suffers 5–12% operator tension and posture bias.',
                  child: SizedBox.shrink(),
                ),
              ],
            );

            final simulatorTile = BentoTile(
              accentTopRule: false,
              title: 'Projective Scale Ambiguity & Cubic Mass Sensitivity',
              subtitle:
                  'Under pinhole projection, pixel length u = f · L / Z. Because bovine mass scales with 3D volume (W ∝ s³), any pixel error Δr in detected sticker radius compounds cubically.',
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Simulated edge error (Δr)',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '±${_pixelError.toStringAsFixed(1)} px',
                          style: HigTypography.mono(
                            color: c.accent,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: c.accent,
                        inactiveTrackColor: c.separator,
                        thumbColor: c.accent,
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
                    const SizedBox(height: 10),
                    _CubicDriftBar(
                      label: 'Ø 4.4 cm Dataset Sticker (r ≈ 18.5 px)',
                      pct: err44Pct,
                      maxPct: 80.0,
                      tint: err44Pct > 18 ? c.red : c.amber,
                    ),
                    const SizedBox(height: 16),
                    _CubicDriftBar(
                      label: 'Ø 20.0 cm Rigid Field Disc (r ≈ 84.0 px)',
                      pct: err200Pct,
                      maxPct: 80.0,
                      tint: c.accent,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'At ±${_pixelError.toStringAsFixed(1)} px contour jitter, our 20.0 cm rigid field marker cuts volumetric scale drift from ${err44Pct.toStringAsFixed(1)}% down to ${err200Pct.toStringAsFixed(1)}%.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 14.8,
                        height: 1.55,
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
                  const SizedBox(height: 24),
                  simulatorTile,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: constraintsCol),
                const SizedBox(width: 26),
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
          code: 'Methodology',
          title: 'Hybrid Classical DIP + Deep Structural Vision',
          subtitle:
              'Direct CNN regression from raw farm photos memorizes chute backgrounds and lighting. CattleWeight enforces geometric invariance across three complementary pillars.',
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 880;
            const p1 = BentoTile(
              monoIndex: 'Classical Image Processing',
              title: 'Deterministic Metric Calibration',
              subtitle:
                  'Color-space chrominance isolation (HSV + CIE LAB), morphological top-hat filtering, and contour circularity measure the physical sticker without neural hallucination.',
              child: MonoTag(text: 'EXACT PIXEL-TO-CM RATIO'),
            );
            const p2 = BentoTile(
              monoIndex: 'Deep Structural Priors',
              title: 'Silhouette, 9-Pt Pose & ViT Depth',
              subtitle:
                  'Fine-tuned neural networks handle visual perception: YOLOv8s-seg masks the cow, YOLOv8s-pose locates skeletal joints, and Depth Pro recovers ribcage curvature.',
              child: MonoTag(text: '2D + 3D ANATOMICAL GEOMETRY'),
            );
            const p3 = BentoTile(
              monoIndex: 'Statistical Sparsity',
              title: 'NMI Screening + L1 LASSO',
              subtitle:
                  'Normalized Mutual Information removes uninformative descriptors before L1-penalized regression learns a compact, cross-herd linear mapping to kilograms.',
              child: MonoTag(text: 'ZERO BACKGROUND OVERFITTING'),
            );

            if (!wide) {
              return const Column(
                children: [
                  Tilt3DCard(maxTiltDeg: 1.8, borderRadius: 16, child: p1),
                  SizedBox(height: 22),
                  Tilt3DCard(maxTiltDeg: 1.8, borderRadius: 16, child: p2),
                  SizedBox(height: 22),
                  Tilt3DCard(maxTiltDeg: 1.8, borderRadius: 16, child: p3),
                ],
              );
            }
            return const IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 4,
                    child: Tilt3DCard(
                      maxTiltDeg: 1.8,
                      borderRadius: 16,
                      child: p1,
                    ),
                  ),
                  SizedBox(width: 24),
                  Expanded(
                    flex: 5,
                    child: Tilt3DCard(
                      maxTiltDeg: 1.8,
                      borderRadius: 16,
                      child: p2,
                    ),
                  ),
                  SizedBox(width: 24),
                  Expanded(
                    flex: 4,
                    child: Tilt3DCard(
                      maxTiltDeg: 1.8,
                      borderRadius: 16,
                      child: p3,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        BentoTile(
          monoIndex: 'Original Contributions · Muhammad Talal Khan',
          title:
              'Two-Stage Sticker Verification Pipeline & True-Circle Foreshortening Recovery',
          subtitle:
              'Unlike offline batch scripts in prior literature where a single mis-detected or curved marker silently corrupts mass predictions cubically (ΔW/W ≈ 3·Δr/r), KiloMoo introduces two human-in-the-loop geometric safeguards:',
          child: LayoutBuilder(
            builder: (ctx, cns) {
              final side = cns.maxWidth >= 760;
              final cardA = Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Decoupled Sticker Selection & Verification Stage',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Separates fast DIP sticker locking (/predict/sticker-preview) and live physical diameter switching (4.4 cm / 20.0 cm / custom) from heavy 3D ViT inference (/predict), preventing false contour locks before volumetric computation runs.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 14.3,
                        height: 1.52,
                      ),
                    ),
                  ],
                ),
              );
              final cardB = Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2. Optional True-Circle Adjustment (Two-Opposite-Point Rule)',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'When a sticker curves over the ribcage or tilts at angle θ, only the perpendicular axis foreshortens (D·cos θ) while the major span retains true physical diameter D. Constraining manual adjustment strictly to a true circle touching at minimum two opposite points recovers exact physical scale.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 14.3,
                        height: 1.52,
                      ),
                    ),
                  ],
                ),
              );
              if (!side) {
                return Column(
                  children: [
                    cardA,
                    const SizedBox(height: 14),
                    cardB,
                    const SizedBox(height: 18),
                    const Tilt3DCard(
                      maxTiltDeg: 1.8,
                      borderRadius: 18,
                      child: CurvedSticker3DDemo(),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cardA),
                      const SizedBox(width: 18),
                      Expanded(child: cardB),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Tilt3DCard(
                    maxTiltDeg: 1.8,
                    borderRadius: 18,
                    child: CurvedSticker3DDemo(),
                  ),
                ],
              );
            },
          ),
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
          code: 'Technical Pipeline',
          title: 'Interactive 6-Stage Computer Vision & ML Architecture',
          subtitle:
              'Click any pipeline stage below to inspect its mathematical operator, tensor contract, latency profile, and production reliability guardrails.',
        ),
        const SizedBox(height: 28),

        BentoTile(
          recessed: true,
          padding: const EdgeInsets.all(24),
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
                          width: 24,
                          height: 2,
                          color: i < _selectedPipelineStage
                              ? c.accent
                              : c.separator,
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 5,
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
        const SizedBox(height: 24),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: BentoTile(
            key: ValueKey('stage-${stage.code}'),
            accentTopRule: true,
            monoIndex: '${stage.code} · ${stage.modulePath}',
            title: stage.title,
            subtitle: stage.summary,
            trailing: MonoTag(
              text: stage.latencyLabel,
              tint: c.accent,
            ),
            child: LayoutBuilder(
              builder: (ctx, cns) {
                final wide = cns.maxWidth >= 780;
                final mathBox = Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.separator),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FORMULATION & OPERATOR',
                        style: HigTypography.mono(
                          color: c.tertiaryLabel,
                          fontSize: 11.2,
                          letterSpacing: 0.75,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        stage.formula,
                        style: HigTypography.mono(
                          color: c.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        stage.inputsOutputs,
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 14.8,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                );

                final guardrailBox = Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.separator),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RELIABILITY GUARDRAIL',
                        style: HigTypography.mono(
                          color: c.amber,
                          fontSize: 11.2,
                          letterSpacing: 0.75,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        stage.engineeringGuardrail,
                        style: TextStyle(
                          color: c.label,
                          fontSize: 14.8,
                          height: 1.55,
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
                            size: 17,
                            color: c.accent,
                          ),
                          label: Text(
                            'Next Stage (${_kPipelineStages[(_selectedPipelineStage + 1) % _kPipelineStages.length].code})',
                            style: HigTypography.mono(
                              color: c.accent,
                              fontSize: 12,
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
                      const SizedBox(height: 18),
                      guardrailBox,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: mathBox),
                    const SizedBox(width: 22),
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
          code: 'Feature Engineering',
          title: '102 Anatomical, Contour & Volumetric Descriptors',
          subtitle:
              'Every cattle frame is mapped into 102 physically grounded measurements across three geometric families before NMI screening retains 98 active predictors.',
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 840;

            const poseTile = BentoTile(
              monoIndex: '44 Skeletal Pose Features',
              title: '8 Canonical Biometrics + 36 Pairwise KPDs',
              subtitle:
                  'Computed from the 9 anatomical landmarks after scaling pixel coordinates by the sticker normalization factor s.',
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  MonoTag(text: 'WITHERS HEIGHT'),
                  MonoTag(text: 'HIP HEIGHT'),
                  MonoTag(text: 'BODY LENGTH'),
                  MonoTag(text: 'HEART GIRTH PROXY'),
                  MonoTag(text: 'FLANK DEPTH'),
                  MonoTag(text: '36 PAIRWISE KPDs'),
                ],
              ),
            );

            const cloudTile = BentoTile(
              monoIndex: '24 Volumetric 3D Features',
              title: 'Point-Cloud Hull, PCA Axes & SDCPC',
              subtitle:
                  'Captures barrel thickness and ribcage roundness invisible to 2D side silhouettes.',
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  MonoTag(text: '3D CONVEX HULL VOLUME'),
                  MonoTag(text: '3D SURFACE AREA'),
                  MonoTag(text: 'PCA λ₁, λ₂, λ₃'),
                  MonoTag(text: 'SDCPC POLAR HISTOGRAMS'),
                ],
              ),
            );

            if (!wide) {
              return const Column(
                children: [
                  poseTile,
                  SizedBox(height: 24),
                  cloudTile,
                ],
              );
            }
            return const IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 7, child: poseTile),
                  SizedBox(width: 26),
                  Expanded(flex: 5, child: cloudTile),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),

        BentoTile(
          monoIndex:
              'FAMILY C // 34 CLASSICAL 2D DIP DESCRIPTORS + NMI SELECTION',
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
              size: 16,
              color: c.accent,
            ),
            label: Text(
              _expandDipFormulas ? 'Collapse Specs' : 'Expand 34 Descriptors',
              style: HigTypography.mono(color: c.accent, fontSize: 12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: const [
                  MonoTag(text: 'SCALED AREA & PERIMETER'),
                  MonoTag(text: 'ELLIPSE AXES'),
                  MonoTag(text: 'ECCENTRICITY & SOLIDITY'),
                  MonoTag(text: '7 HU MOMENTS'),
                  MonoTag(text: 'CENTROID SIGNATURE'),
                  MonoTag(text: 'BEAM ANGLE (BAS)'),
                  MonoTag(text: 'FREEMAN CHAIN CODES'),
                ],
              ),
              if (_expandDipFormulas) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.separator),
                  ),
                  child: Text(
                    '• Region & Convex Geometry (11): Scaled area (s²·A), perimeter (s·P), convex hull area & perimeter, solidity (A/A_hull), extent, equivalent diameter, fitted-ellipse major/minor axis lengths, eccentricity, and circularity (4πA/P²).\n'
                    '• Hu Moment Invariants (7): Log-transformed central normalized moments capturing mass distribution symmetry.\n'
                    '• Centroid Distance & Beam Angle Statistics (8): Mean, standard deviation, skewness, and kurtosis of radial contour distances and boundary curvature angles.\n'
                    '• 8-Directional Freeman Chain Code Histogram (8): Normalized directional step frequencies along the outer cow contour.',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14.8,
                      height: 1.62,
                    ),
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
          code: 'Model & Evaluation',
          title: 'Animal-Grouped Validation & Cross-Dataset Benchmarks',
          subtitle:
              'Evaluated on 4,548 side-view cattle photographs (2,603 B3 + 1,945 B4) using an animal-grouped 70 / 15 / 15 split by (batch, animal_id) so zero cattle span train and test.',
        ),
        const SizedBox(height: 28),

        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 780;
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
                    if (i < cards.length - 1) const SizedBox(width: 18),
                  ],
                ],
              );
            }
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 16),
                    Expanded(child: cards[1]),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: cards[2]),
                    const SizedBox(width: 16),
                    Expanded(child: cards[3]),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        BentoTile(
          accentTopRule: true,
          monoIndex: 'Benchmark Results (Lower MAE Is Better)',
          title: 'Comparative Performance Across Regimes & Ablations',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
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
              const SizedBox(height: 24),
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
        return const [
          _MetricBarRow(
            model: 'Random Forest (2D + 3D + Pose, 98 NMI features)',
            maeKg: 21.56,
            note: '14.63% MAPE · Best within-distribution B3 accuracy',
            primary: true,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'OLS Linear Regression (NMI-filtered)',
            maeKg: 22.35,
            note: '15.05% MAPE · Unregularized baseline',
            primary: false,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'LASSO Regression (Deployed Production Bundle)',
            maeKg: 24.27,
            note: '16.51% MAPE · Sparse L1 model chosen for cross-herd stability',
            primary: true,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'Botazzo Rozendo et al. (2025) — Reference Paper Best B3',
            maeKg: 25.45,
            note: 'Published B3 benchmark baseline',
            primary: false,
          ),
        ];
      case 1:
        return const [
          _MetricBarRow(
            model: 'LASSO Regression — Unseen B4 Herd (Outliers Removed)',
            maeKg: 21.80,
            note: '13.91% MAPE · Trained strictly on B3, zero B4 fine-tuning',
            primary: true,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'LASSO Regression — Unseen B4 Herd (All Frames Included)',
            maeKg: 21.96,
            note: '14.03% MAPE · Strong cross-camera / cross-farm transfer',
            primary: true,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'Botazzo Rozendo et al. (2025) — Reference Paper B4',
            maeKg: 24.56,
            note: 'Published cross-dataset benchmark baseline',
            primary: false,
          ),
        ];
      case 2:
        return const [
          _MetricBarRow(
            model: 'Random Forest — Full 2D + 3D Point Cloud (102 features)',
            maeKg: 21.56,
            note: 'Adding 24 Depth Pro 3D features reduces RF MAE by 0.89 kg',
            primary: true,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'Random Forest — 2D Silhouette + Pose Only (78 features)',
            maeKg: 22.45,
            note: 'Without monocular 3D point-cloud descriptors',
            primary: false,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'LASSO — Full 2D + 3D Point Cloud',
            maeKg: 24.27,
            note: '0.53 kg improvement over 2D-only LASSO (24.80 kg)',
            primary: true,
          ),
          SizedBox(height: 16),
          _MetricBarRow(
            model: 'LASSO — 2D Silhouette + Pose Only',
            maeKg: 24.80,
            note: '2D-only linear ablation',
            primary: false,
          ),
        ];
      default:
        return const [
          _MetricBarRow(
            model: 'Human Ground-Truth Keypoints (Upper-Bound Oracle)',
            maeKg: 21.30,
            note: 'Manual anatomical annotations on B3 test split',
            primary: false,
          ),
          SizedBox(height: 16),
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
          code: 'Technology Stack',
          title: 'End-to-End Engineering Architecture',
          subtitle:
              'Single-source-of-truth Python vision package shared identically between Kaggle GPU training notebooks and the FastAPI inference server, paired with a unified Flutter Web & Android client.',
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 840;
            const visionTile = BentoTile(
              title: 'DIP, Neural Perception & Statistical Learning',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  MonoTag(text: 'Python 3.11+'),
                  MonoTag(text: 'OpenCV (cv2)'),
                  MonoTag(text: 'NumPy & SciPy'),
                  MonoTag(text: 'PyTorch'),
                  MonoTag(text: 'YOLOv8-seg & Pose'),
                  MonoTag(text: 'Apple Depth Pro'),
                  MonoTag(text: 'scikit-learn (NMI + LASSO)'),
                ],
              ),
            );

            const serviceTile = BentoTile(
              title: 'Asynchronous Backend & Herd Store',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  MonoTag(text: 'FastAPI (/api/v1)'),
                  MonoTag(text: 'SQLModel ORM'),
                  MonoTag(text: 'PostgreSQL 16 / SQLite'),
                  MonoTag(text: 'bcrypt + PyJWT'),
                  MonoTag(text: 'Pytest (41 tests)'),
                ],
              ),
            );

            const clientTile = BentoTile(
              title: 'Unified Flutter Web & Mobile Studio',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  MonoTag(text: 'Flutter 3 (Web & Android)'),
                  MonoTag(text: 'Provider state management'),
                  MonoTag(text: 'Bounded FIFO queue'),
                  MonoTag(text: 'CustomPainter charts'),
                  MonoTag(text: 'HTTP multipart client'),
                  MonoTag(text: 'Inter + JetBrains Mono'),
                ],
              ),
            );

            if (!wide) {
              return const Column(
                children: [
                  visionTile,
                  SizedBox(height: 22),
                  serviceTile,
                  SizedBox(height: 22),
                  clientTile,
                ],
              );
            }
            return const Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 7, child: visionTile),
                      SizedBox(width: 26),
                      Expanded(flex: 5, child: serviceTile),
                    ],
                  ),
                ),
                SizedBox(height: 24),
                clientTile,
              ],
            );
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 08 // DEVELOPER & CREDITS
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
          code: 'Developer & Attribution',
          title: 'Project Authorship & Data Attribution',
          subtitle:
              'Academic engineering authorship and open-access dataset / methodological acknowledgments.',
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 820;

            final developerCard = BentoTile(
              title: 'Muhammad Talal Khan',
              subtitle:
                  'Designed and engineered the complete KiloMoo platform: classical DIP reference-sticker calibration, YOLOv8 segmentation & 9-keypoint pose pipelines, Apple Depth Pro 3D point-cloud integration, FastAPI backend, and cross-platform Flutter application.',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.chevron_left_slash_chevron_right,
                      size: 18,
                      color: c.accent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Digital Image Processing & Computer Vision Engineering Project',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

            final creditsCard = BentoTile(
              recessed: true,
              title: 'External Data & Methodological Sources',
              subtitle:
                  'Trained and evaluated on the open-access BMGF-LivestockWeight-CV dataset published by Acme AI Ltd. (CC BY 4.0), building on the 2D/3D biometric framework of Botazzo Rozendo et al. (2025).',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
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
                        height: 44,
                        onPressed: () => setState(
                          () => _expandDatasetCredits = !_expandDatasetCredits,
                        ),
                      ),
                      HigButton(
                        label: 'Credits & Citations Modal',
                        icon: CupertinoIcons.doc_text,
                        secondary: true,
                        expand: false,
                        height: 44,
                        onPressed: () => CreditsModal.show(context),
                      ),
                    ],
                  ),
                  if (_expandDatasetCredits) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: c.cardSolid,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.separator),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DATASET · CC BY 4.0',
                            style: HigTypography.mono(
                              color: c.accent,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SelectableText(
                            'Cattle Weight Detection Model + Dataset (12k~) (BMGF-LivestockWeight-CV, Batches B3 & B4).\n'
                            'Creator & Publisher: Acme AI Ltd. (www.acmeai.tech), hosted on Kaggle (sadhliroomyprime).\n'
                            'URL: ${CreditsModal.datasetUrl}\n'
                            'License: Creative Commons Attribution 4.0 International (CC BY 4.0).',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 14,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 10),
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
                                size: 15,
                                color: c.accent,
                              ),
                              label: Text(
                                'Copy Kaggle Dataset Link',
                                style: HigTypography.mono(
                                  color: c.accent,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Divider(height: 24, color: c.separator),
                          Text(
                            'METHODOLOGICAL CITATION',
                            style: HigTypography.mono(
                              color: c.tertiaryLabel,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SelectableText(
                            CreditsModal.paperCitation,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 13.8,
                              height: 1.52,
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
                  const SizedBox(height: 24),
                  creditsCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: developerCard),
                const SizedBox(width: 26),
                Expanded(flex: 6, child: creditsCard),
              ],
            );
          },
        ),
        if (widget.isPublic) ...[
          const SizedBox(height: 36),
          BentoTile(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 14,
              children: [
                Text(
                  'Ready to inspect live cattle frames and test the 6-stage pipeline?',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Wrap(
                  spacing: 12,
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
                      accentFill: !c.isDark,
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

class _TopIndexPill extends StatelessWidget {
  const _TopIndexPill({
    required this.title,
    required this.active,
    required this.onTap,
  });

  final String title;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Text(
                  title,
                  style: TextStyle(
                    color: active ? c.label : c.secondaryLabel,
                    fontSize: 13.8,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 2.5,
                width: active ? 28 : 0,
                decoration: BoxDecoration(
                  color: active ? c.accent : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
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
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: isMobile ? 24 : 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.7,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Text(
            subtitle,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 16.5,
              height: 1.58,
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
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.0,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HigTypography.mono(color: c.accent, fontSize: 11.8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          caption,
          style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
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
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '+${pct.toStringAsFixed(1)}% vol/mass drift',
              style: HigTypography.mono(
                color: tint,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 8,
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

class _StageStepButton extends StatefulWidget {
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
  State<_StageStepButton> createState() => _StageStepButtonState();
}

class _StageStepButtonState extends State<_StageStepButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final liftY = widget.active ? -3.0 : (_hovered ? -2.0 : 0.0);
    final mat = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..translateByDouble(0.0, liftY, 0.0, 1.0)
      ..rotateX(widget.active ? -0.05 : (_hovered ? -0.03 : 0.0));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: TweenAnimationBuilder<Matrix4>(
          tween: Matrix4Tween(begin: mat, end: mat),
          duration: const Duration(milliseconds: 160),
          curve: HigMotion.easeOut,
          builder: (context, m, child) => Transform(
            alignment: Alignment.center,
            transform: m,
            child: child,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: widget.active ? c.accent : c.cardSolid,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: widget.active
                    ? c.accent
                    : (_hovered ? c.accent.withValues(alpha: 0.45) : c.separator),
              ),
              boxShadow: widget.active || _hovered
                  ? [
                      BoxShadow(
                        color: c.accent.withValues(
                          alpha: widget.active ? 0.22 : 0.10,
                        ),
                        blurRadius: widget.active ? 14 : 8,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              '${widget.code} · ${widget.label}',
              style: TextStyle(
                color: widget.active ? Colors.white : c.label,
                fontSize: 13.6,
                fontWeight: widget.active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: active ? c.accent : c.surfaceWell,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : c.secondaryLabel,
              fontSize: 14.2,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(15),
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
                    fontSize: 15.2,
                    fontWeight: primary ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '${maeKg.toStringAsFixed(2)} kg MAE',
                style: HigTypography.mono(
                  color: primary ? c.accent : c.secondaryLabel,
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Container(
              height: 7,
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
          const SizedBox(height: 8),
          Text(
            note,
            style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
          ),
        ],
      ),
    );
  }
}
