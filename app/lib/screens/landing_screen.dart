import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/hig_widgets.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  bool _fieldStandard10Cm = true;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final horizontalPad = (viewportW * 0.04).clamp(20.0, 48.0);

    return Scaffold(
      body: AuroraBackground(
        child: Column(
          children: [
            PublicTopBar(
              activeTab: 'overview',
              onOverview: () {},
              onAbout: state.openPublicAbout,
              onSignIn: () => state.openAuth(register: false),
              onGetStarted: () => state.openAuth(register: true),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  viewportW >= 960 ? 52 : 32,
                  horizontalPad,
                  64,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1380),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // =================================================
                          // 1. SPACIOUS EDITORIAL HERO (7 : 5 ASYMMETRIC SPLIT)
                          // =================================================
                          FadeSlideIn(
                            child: LayoutBuilder(
                              builder: (ctx, constraints) {
                                final isDesktop = constraints.maxWidth >= 980;
                                final heroCopy = _buildHeroEditorialCopy(
                                  context,
                                  c,
                                  state,
                                  isDesktop: isDesktop,
                                );
                                const specimenViewport =
                                    _InteractiveVisionViewport();

                                if (!isDesktop) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      heroCopy,
                                      const SizedBox(height: 32),
                                      specimenViewport,
                                    ],
                                  );
                                }

                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(flex: 7, child: heroCopy),
                                    const SizedBox(width: 40),
                                    const Expanded(
                                      flex: 5,
                                      child: specimenViewport,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          SizedBox(height: viewportW >= 960 ? 72 : 48),

                          // Section Divider Header
                          FadeSlideIn(
                            delayMs: 60,
                            child: _EditorialSectionDivider(
                              index: 'SYSTEM ARCHITECTURE // 01–05',
                              title:
                                  'Engineered around projective geometry, anatomical landmarks, and asynchronous field execution.',
                            ),
                          ),
                          const SizedBox(height: 24),

                          // =================================================
                          // 2. CALCULATED-CHAOS ASYMMETRIC BENTO GRID
                          // =================================================
                          FadeSlideIn(
                            delayMs: 100,
                            child: LayoutBuilder(
                              builder: (ctx, constraints) {
                                final isDesktop = constraints.maxWidth >= 960;
                                final isTablet = constraints.maxWidth >= 660;

                                final tileCalibration =
                                    _buildCalibrationAnchorTile(c);
                                final tileDipLock = _buildDipLockTile(c);
                                final tileAsyncQueue = _buildQueueTile(c);
                                final tileDepthCloud = _buildDepthCloudTile(c);
                                final tilePoseBenchmark =
                                    _buildPoseBenchmarkTile(c, state);

                                if (!isTablet) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      tileCalibration,
                                      const SizedBox(height: 16),
                                      tileDipLock,
                                      const SizedBox(height: 16),
                                      tileAsyncQueue,
                                      const SizedBox(height: 16),
                                      tileDepthCloud,
                                      const SizedBox(height: 16),
                                      tilePoseBenchmark,
                                    ],
                                  );
                                }

                                if (!isDesktop) {
                                  // Tablet reflow: full-width anchor + asymmetric pairs
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      tileCalibration,
                                      const SizedBox(height: 16),
                                      IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              flex: 5,
                                              child: tileDipLock,
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              flex: 7,
                                              child: tileAsyncQueue,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      tileDepthCloud,
                                      const SizedBox(height: 16),
                                      tilePoseBenchmark,
                                    ],
                                  );
                                }

                                // Desktop Asymmetric Composition:
                                // Row A: [ 8-col Tall Calibration Anchor ] + [ 4-col Unequal Vertical Stack ]
                                // Row B: [ 5-col Depth Point Cloud Well ] + [ 7-col Pose & Benchmark Matrix ]
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            flex: 8,
                                            child: tileCalibration,
                                          ),
                                          const SizedBox(width: 18),
                                          Expanded(
                                            flex: 4,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                tileDipLock,
                                                const SizedBox(height: 18),
                                                Expanded(child: tileAsyncQueue),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            flex: 5,
                                            child: tileDepthCloud,
                                          ),
                                          const SizedBox(width: 18),
                                          Expanded(
                                            flex: 7,
                                            child: tilePoseBenchmark,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 24),

                          // =================================================
                          // 3. FULL-WIDTH ARCHITECTURAL MONOGRAPH & STUDIO BAR
                          // =================================================
                          FadeSlideIn(
                            delayMs: 150,
                            child: _buildFullWidthStudioBanner(
                              context,
                              c,
                              state,
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Understated Footer Strip with Developer + Subtle Credits trigger
                          _buildEditorialFooter(context, c, state),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroEditorialCopy(
    BuildContext context,
    HigColors c,
    AppState state, {
    required bool isDesktop,
  }) {
    final headlineSize = isDesktop ? 54.0 : 38.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MonoTag(
              text: 'MONOCULAR CV · 3D DEPTH BIOMETRY',
              tint: c.accent,
              dotColor: c.accent,
            ),
            MonoTag(text: 'YOLOV8-SEG · POSE · DEPTH PRO · LASSO'),
          ],
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Text(
            'Estimate Cattle Weight From a Single Photograph.',
            style: HigTypography.display(
              color: c.label,
              fontSize: headlineSize,
              letterSpacing: isDesktop ? -2.0 : -1.4,
              height: 1.06,
            ),
          ),
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 610),
          child: Text(
            'CattleWeight replaces stationary walk-on weighbridges with calibrated reference-disc geometry, 9-landmark skeletal pose estimation, and monocular 3D point-cloud reconstruction — built for rapid, non-contact livestock assessment.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: isDesktop ? 16.5 : 15.2,
              height: 1.58,
            ),
          ),
        ),
        const SizedBox(height: 30),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            HigButton(
              label: 'Launch Weighing Studio',
              trailingIcon: CupertinoIcons.arrow_right,
              expand: false,
              height: 50,
              onPressed: () => state.openAuth(register: false),
            ),
            HigButton(
              label: 'Read Technical Monograph',
              icon: CupertinoIcons.book,
              secondary: true,
              expand: false,
              height: 50,
              onPressed: state.openPublicAbout,
            ),
          ],
        ),
        const SizedBox(height: 36),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
          decoration: BoxDecoration(
            color: c.surfaceWell.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.separator),
          ),
          child: Wrap(
            spacing: 28,
            runSpacing: 14,
            children: const [
              _HeroTelemetryCell(
                value: '4,548',
                unit: 'FRAMES',
                caption: 'Animal-grouped split',
              ),
              _HeroTelemetryCell(
                value: '98.0%',
                unit: 'LOCK',
                caption: 'Unseen B3 marker rate',
              ),
              _HeroTelemetryCell(
                value: '102',
                unit: 'FEATURES',
                caption: '2D + 3D + pose vector',
              ),
              _HeroTelemetryCell(
                value: '21.8',
                unit: 'KG MAE',
                caption: 'Cross-dataset B4 LASSO',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCalibrationAnchorTile(HigColors c) {
    final diamCm = _fieldStandard10Cm ? 10.0 : 4.4;
    final approxRadiusPx = _fieldStandard10Cm ? 42.0 : 18.5;
    final onePxVolErrorPct =
        ((math.pow((approxRadiusPx + 1.0) / approxRadiusPx, 3) - 1.0) * 100.0);

    return BentoTile(
      monoIndex: '01 // PROJECTIVE SCALE CALIBRATION',
      title: 'Two-Stage Human-in-the-Loop Reference Geometry',
      subtitle:
          'Single-view cameras collapse metric depth: a 400 kg cow at 5 m projects identically to a 200 kg calf at 3.5 m. Because mass scales cubically with linear scale (W ∝ s³), CattleWeight verifies the circular reference disc in ~0.4 s before committing 3D compute.',
      accentTopRule: true,
      trailing: MonoTag(
        text: 'STEP-1 · ~400 MS',
        tint: c.amber,
        dotColor: c.amber,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: c.surfaceWell,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.separator),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'INTERACTIVE SCALE SENSITIVITY PREVIEW',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HigTypography.mono(
                          color: c.tertiaryLabel,
                          fontSize: 10.4,
                          letterSpacing: 0.75,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        _InlineToggleChip(
                          label: 'Ø 10.0 cm Field',
                          active: _fieldStandard10Cm,
                          onTap: () =>
                              setState(() => _fieldStandard10Cm = true),
                        ),
                        _InlineToggleChip(
                          label: 'Ø 4.4 cm Dataset',
                          active: !_fieldStandard10Cm,
                          onTap: () =>
                              setState(() => _fieldStandard10Cm = false),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    _SpecMetric(
                      label: 'PHYSICAL DIAMETER',
                      value: '${diamCm.toStringAsFixed(1)} cm',
                      accent: c.amber,
                    ),
                    _SpecMetric(
                      label: 'TYPICAL RADIUS @ 3.8M',
                      value: '${approxRadiusPx.toStringAsFixed(1)} px',
                      accent: c.label,
                    ),
                    _SpecMetric(
                      label: '±1 PX CUBIC DRIFT',
                      value: '±${onePxVolErrorPct.toStringAsFixed(1)}%',
                      accent: _fieldStandard10Cm ? c.accent : c.red,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  _fieldStandard10Cm
                      ? 'Rigid 10.0 cm PVC/card disc more than halves per-pixel quantization sensitivity and eliminates ribcage curvature warp.'
                      : '4.4 cm BMGF dataset sticker supported natively via live in-memory diameter switching — change cm anytime without re-uploading.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 12.6,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              MonoTag(text: 'HSV CHROMA GATE'),
              MonoTag(text: 'CIE LAB COAT CONTRAST'),
              MonoTag(text: 'WHITE TOP-HAT'),
              MonoTag(text: 'RED + CROSSHAIR CLOSING'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDipLockTile(HigColors c) {
    return BentoTile(
      monoIndex: '02 // CLASSICAL DIP DETECTOR',
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '98.0%',
                style: TextStyle(
                  color: c.label,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.6,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '49 / 50 unseen B3 cattle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HigTypography.mono(
                    color: c.accent,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Shade-tolerant yellow segmentation with morphological crosshair bridging locks markers under barn shadows and red fawn coats.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueTile(HigColors c) {
    return BentoTile(
      monoIndex: '03 // NON-BLOCKING EXECUTION',
      title: 'Sequential Multi-Cattle Queue',
      subtitle:
          'Upload a batch, verify sticker locks back-to-back, and switch marker cm live in memory while Depth Pro drains sequentially.',
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _MiniQueuePreviewRow(
            tag: '103_s_169_F.jpg',
            badge: '169.4 kg ✓',
            badgeTint: c.accent,
          ),
          const SizedBox(height: 8),
          _MiniQueuePreviewRow(
            tag: '121_s_194_F.jpg',
            badge: '3D WORKER ACTIVE',
            badgeTint: c.amber,
          ),
          const SizedBox(height: 8),
          _MiniQueuePreviewRow(
            tag: '148_s_212_M.jpg',
            badge: 'QUEUED #1 · FIFO',
            badgeTint: c.secondaryLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildDepthCloudTile(HigColors c) {
    return BentoTile(
      monoIndex: '04 // VOLUMETRIC RECONSTRUCTION',
      title: 'Masked Apple Depth Pro & Otsu 3D Cloud',
      subtitle:
          '2D side silhouettes cannot distinguish narrow frames from deep-chested cattle. Masking background clutter prior to ViT depth estimation isolates ribcage barrel relief.',
      child: Container(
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
              'X = (u − cₓ)·Z / f   ·   Y = (v − cᵧ)·Z / f',
              style: HigTypography.mono(
                color: c.cyan,
                fontSize: 11.8,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Otsu z-histogram thresholding strips residual boundary bleed before extracting 3D convex-hull volume, surface area, PCA eigenvalues, and SDCPC curvature.',
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 12.6,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPoseBenchmarkTile(HigColors c, AppState state) {
    return BentoTile(
      monoIndex: '05 // ANATOMICAL POSE & EMPIRICAL ACCURACY',
      title: '9-Keypoint Skeleton & Cross-Dataset Generalization',
      subtitle:
          'Fine-tuned YOLOv8s-pose achieves 0.996–1.000 landmark confidence (0.26 kg MAE gap vs. human ground-truth keypoints), driving 102 NMI-filtered shape descriptors.',
      trailing: TextButton(
        onPressed: state.openPublicAbout,
        child: Text(
          'Full Benchmarks →',
          style: HigTypography.mono(color: c.accent, fontSize: 11),
        ),
      ),
      child: Column(
        children: [
          _CompactBenchmarkBar(
            label: 'B3 Test Split · Random Forest (98 NMI features)',
            valueText: '21.56 kg MAE  (14.63% MAPE)',
            fraction: 21.56 / 28.0,
            highlight: true,
          ),
          const SizedBox(height: 12),
          _CompactBenchmarkBar(
            label: 'B4 Cross-Dataset Unseen Herd · LASSO Regression',
            valueText: '21.80 kg MAE  (vs. 24.56 kg baseline)',
            fraction: 21.80 / 28.0,
            highlight: true,
          ),
          const SizedBox(height: 12),
          _CompactBenchmarkBar(
            label: 'Reference Paper Baseline (Botazzo Rozendo et al., 2025)',
            valueText: '25.45 kg B3  ·  24.56 kg B4',
            fraction: 25.45 / 28.0,
            highlight: false,
          ),
        ],
      ),
    );
  }

  Widget _buildFullWidthStudioBanner(
    BuildContext context,
    HigColors c,
    AppState state,
  ) {
    return BentoTile(
      recessed: true,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 24,
        runSpacing: 18,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'READY FOR LIVE CALIBRATION & HERD TELEMETRY',
                  style: HigTypography.mono(
                    color: c.accent,
                    fontSize: 10.8,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Test 50 unseen B3 cattle frames or upload field photographs in the Studio.',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Includes per-photo live sticker cm switching, 9-point pose skeleton overlays, and longitudinal ear-tag records.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              HigButton(
                label: 'Explore 8-Section Methodology',
                secondary: true,
                expand: false,
                onPressed: state.openPublicAbout,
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
    );
  }

  Widget _buildEditorialFooter(
    BuildContext context,
    HigColors c,
    AppState state,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 10,
        children: [
          Text(
            'Developed by Muhammad Talal Khan  ·  Digital Image Processing & Computer Vision',
            style: TextStyle(
              color: c.tertiaryLabel,
              fontSize: 12.4,
            ),
          ),
          Wrap(
            spacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: state.openPublicAbout,
                child: Text(
                  'About & Architecture',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 12.4),
                ),
              ),
              TextButton.icon(
                onPressed: () => CreditsModal.show(context),
                icon: Icon(
                  CupertinoIcons.doc_text,
                  size: 13,
                  color: c.secondaryLabel,
                ),
                label: Text(
                  'Dataset & Paper Credits (CC BY 4.0)',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 12.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Interactive Computer-Vision Specimen Viewport in the Hero right column.
class _InteractiveVisionViewport extends StatefulWidget {
  const _InteractiveVisionViewport();

  @override
  State<_InteractiveVisionViewport> createState() =>
      _InteractiveVisionViewportState();
}

class _InteractiveVisionViewportState
    extends State<_InteractiveVisionViewport> {
  bool _showMask = true;
  bool _showSticker = true;
  bool _showPose = true;
  bool _showCloud = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final activeLayers = [
      if (_showMask) 'MASK',
      if (_showSticker) 'DISC',
      if (_showPose) 'POSE-9',
      if (_showCloud) 'CLOUD-3D',
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.separator),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top optical instrument header bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  border: Border(bottom: BorderSide(color: c.separator)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: c.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SPECIMEN TELEMETRY // INTERACTIVE OVERLAY',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HigTypography.mono(
                          color: c.secondaryLabel,
                          fontSize: 10.4,
                          letterSpacing: 0.75,
                        ),
                      ),
                    ),
                    Text(
                      '169.4 KG',
                      style: HigTypography.mono(
                        color: c.label,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),

              // Schematic Vision Canvas
              SizedBox(
                height: 276,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CustomPaint(
                      painter: _SpecimenSchematicPainter(
                        colors: c,
                        showMask: _showMask,
                        showSticker: _showSticker,
                        showPose: _showPose,
                        showCloud: _showCloud,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),

              // Interactive Layer Toggles
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOGGLE PIPELINE LAYERS',
                      style: HigTypography.mono(
                        color: c.tertiaryLabel,
                        fontSize: 9.8,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _InlineToggleChip(
                          label: '01 Silhouette',
                          active: _showMask,
                          onTap: () => setState(() => _showMask = !_showMask),
                        ),
                        _InlineToggleChip(
                          label: '02 Ø Sticker',
                          active: _showSticker,
                          onTap: () =>
                              setState(() => _showSticker = !_showSticker),
                        ),
                        _InlineToggleChip(
                          label: '03 9-Pt Pose',
                          active: _showPose,
                          onTap: () => setState(() => _showPose = !_showPose),
                        ),
                        _InlineToggleChip(
                          label: '04 3D Cloud',
                          active: _showCloud,
                          onTap: () => setState(() => _showCloud = !_showCloud),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceWell,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: c.separator),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'ACTIVE: ${activeLayers.isEmpty ? "RAW FRAME" : activeLayers.join(" + ")}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HigTypography.mono(
                                color: c.secondaryLabel,
                                fontSize: 10.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            's = 2.27 px/mm',
                            style: HigTypography.mono(
                              color: c.accent,
                              fontSize: 10.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecimenSchematicPainter extends CustomPainter {
  _SpecimenSchematicPainter({
    required this.colors,
    required this.showMask,
    required this.showSticker,
    required this.showPose,
    required this.showCloud,
  });

  final HigColors colors;
  final bool showMask;
  final bool showSticker;
  final bool showPose;
  final bool showCloud;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = colors.surfaceWell;
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Calibrated coordinate reticle grid
    final gridPaint = Paint()
      ..color = colors.separator.withValues(alpha: 0.65)
      ..strokeWidth = 0.7;
    const step = 28.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    Offset pt(double rx, double ry) =>
        Offset(size.width * rx, size.height * ry);

    // Side-view cattle anatomical profile polygon
    final silhouette = Path()
      ..moveTo(pt(0.13, 0.43).dx, pt(0.13, 0.43).dy) // poll / head top
      ..quadraticBezierTo(
        pt(0.08, 0.50).dx,
        pt(0.08, 0.50).dy,
        pt(0.10, 0.56).dx,
        pt(0.10, 0.56).dy,
      ) // muzzle
      ..quadraticBezierTo(
        pt(0.17, 0.58).dx,
        pt(0.17, 0.58).dy,
        pt(0.24, 0.61).dx,
        pt(0.24, 0.61).dy,
      ) // brisket
      ..lineTo(pt(0.27, 0.87).dx, pt(0.27, 0.87).dy) // fore leg front
      ..lineTo(pt(0.32, 0.87).dx, pt(0.32, 0.87).dy) // fore hoof
      ..lineTo(pt(0.34, 0.65).dx, pt(0.34, 0.65).dy) // fore chest bottom
      ..cubicTo(
        pt(0.46, 0.69).dx,
        pt(0.46, 0.69).dy,
        pt(0.60, 0.68).dx,
        pt(0.60, 0.68).dy,
        pt(0.71, 0.63).dx,
        pt(0.71, 0.63).dy,
      ) // barrel underline / flank
      ..lineTo(pt(0.74, 0.87).dx, pt(0.74, 0.87).dy) // hind leg front
      ..lineTo(pt(0.80, 0.87).dx, pt(0.80, 0.87).dy) // hind hoof
      ..lineTo(pt(0.83, 0.58).dx, pt(0.83, 0.58).dy) // stifle / thigh
      ..quadraticBezierTo(
        pt(0.88, 0.43).dx,
        pt(0.88, 0.43).dy,
        pt(0.85, 0.31).dx,
        pt(0.85, 0.31).dy,
      ) // pin bone
      ..cubicTo(
        pt(0.72, 0.30).dx,
        pt(0.72, 0.30).dy,
        pt(0.55, 0.31).dx,
        pt(0.55, 0.31).dy,
        pt(0.35, 0.27).dx,
        pt(0.35, 0.27).dy,
      ) // topline -> withers
      ..quadraticBezierTo(
        pt(0.24, 0.33).dx,
        pt(0.24, 0.33).dy,
        pt(0.18, 0.39).dx,
        pt(0.18, 0.39).dy,
      ) // neck crest
      ..close();

    if (showMask) {
      canvas.drawPath(
        silhouette,
        Paint()..color = colors.accent.withValues(alpha: 0.14),
      );
      canvas.drawPath(
        silhouette,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = colors.accent.withValues(alpha: 0.85),
      );
    } else {
      canvas.drawPath(
        silhouette,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = colors.secondaryLabel.withValues(alpha: 0.45),
      );
    }

    // 3D Point-Cloud lattice inside silhouette
    if (showCloud) {
      canvas.save();
      canvas.clipPath(silhouette);
      for (double rx = 0.20; rx <= 0.84; rx += 0.036) {
        for (double ry = 0.28; ry <= 0.84; ry += 0.055) {
          final zRelief =
              math.exp(-math.pow((rx - 0.53) / 0.22, 2)) *
              math.exp(-math.pow((ry - 0.48) / 0.16, 2));
          final dotColor = Color.lerp(
            colors.tertiaryLabel,
            colors.cyan,
            zRelief.clamp(0.0, 1.0),
          )!.withValues(alpha: 0.72);
          canvas.drawCircle(
            pt(rx, ry),
            1.2 + zRelief * 1.3,
            Paint()..color = dotColor,
          );
        }
      }
      canvas.restore();
    }

    // 9-Keypoint Anatomical Pose Graph
    if (showPose) {
      final withers = pt(0.35, 0.28);
      final backMid = pt(0.57, 0.31);
      final hip = pt(0.75, 0.31);
      final pinBone = pt(0.84, 0.33);
      final shoulder = pt(0.28, 0.51);
      final chestTop = pt(0.39, 0.29);
      final chestBot = pt(0.38, 0.65);
      final flankTop = pt(0.67, 0.31);
      final flankBot = pt(0.67, 0.64);

      final bonePaint = Paint()
        ..color = colors.label.withValues(alpha: 0.78)
        ..strokeWidth = 1.35;

      canvas.drawLine(withers, backMid, bonePaint);
      canvas.drawLine(backMid, hip, bonePaint);
      canvas.drawLine(hip, pinBone, bonePaint);
      canvas.drawLine(withers, shoulder, bonePaint);
      canvas.drawLine(shoulder, pinBone, bonePaint..strokeWidth = 1.0);

      final girthPaint = Paint()
        ..color = colors.cyan
        ..strokeWidth = 1.5;
      canvas.drawLine(chestTop, chestBot, girthPaint);
      canvas.drawLine(flankTop, flankBot, girthPaint);

      final nodes = [
        withers,
        backMid,
        hip,
        pinBone,
        shoulder,
        chestTop,
        chestBot,
        flankTop,
        flankBot,
      ];
      for (final n in nodes) {
        canvas.drawCircle(n, 4.0, Paint()..color = colors.canvas);
        canvas.drawCircle(n, 2.7, Paint()..color = colors.cyan);
      }
    }

    // Circular Reference Sticker + Red Crosshair
    if (showSticker) {
      final center = pt(0.51, 0.48);
      const r = 13.5;
      canvas.drawCircle(
        center,
        r + 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = colors.amber,
      );
      canvas.drawCircle(center, r, Paint()..color = const Color(0xFFEAB308));
      final crossPaint = Paint()
        ..color = const Color(0xFFDC2626)
        ..strokeWidth = 2.0;
      canvas.drawLine(
        center.translate(-6, 0),
        center.translate(6, 0),
        crossPaint,
      );
      canvas.drawLine(
        center.translate(0, -6),
        center.translate(0, 6),
        crossPaint,
      );
    }

    // Corner optical reticle brackets
    final bracketPaint = Paint()
      ..color = colors.borderHover
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    const m = 10.0;
    const l = 12.0;
    canvas.drawPath(
      Path()
        ..moveTo(m, m + l)
        ..lineTo(m, m)
        ..lineTo(m + l, m),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - m - l, m)
        ..lineTo(size.width - m, m)
        ..lineTo(size.width - m, m + l),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(m, size.height - m - l)
        ..lineTo(m, size.height - m)
        ..lineTo(m + l, size.height - m),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - m - l, size.height - m)
        ..lineTo(size.width - m, size.height - m)
        ..lineTo(size.width - m, size.height - m - l),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpecimenSchematicPainter oldDelegate) =>
      oldDelegate.showMask != showMask ||
      oldDelegate.showSticker != showSticker ||
      oldDelegate.showPose != showPose ||
      oldDelegate.showCloud != showCloud ||
      oldDelegate.colors.isDark != colors.isDark;
}

class _HeroTelemetryCell extends StatelessWidget {
  const _HeroTelemetryCell({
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                color: c.label,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 5),
            Text(
              unit,
              style: HigTypography.mono(
                color: c.accent,
                fontSize: 10.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          style: TextStyle(color: c.tertiaryLabel, fontSize: 11.6),
        ),
      ],
    );
  }
}

class _EditorialSectionDivider extends StatelessWidget {
  const _EditorialSectionDivider({
    required this.index,
    required this.title,
  });

  final String index;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              index,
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
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.7,
              height: 1.24,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineToggleChip extends StatelessWidget {
  const _InlineToggleChip({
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
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? c.accentSubtle : c.tertiaryFill,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: active ? c.accent.withValues(alpha: 0.65) : c.separator,
            ),
          ),
          child: Text(
            label,
            style: HigTypography.mono(
              color: active ? c.accent : c.secondaryLabel,
              fontSize: 10.6,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecMetric extends StatelessWidget {
  const _SpecMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: HigTypography.mono(
            color: c.tertiaryLabel,
            fontSize: 9.8,
            letterSpacing: 0.65,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: HigTypography.mono(
            color: accent,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CompactBenchmarkBar extends StatelessWidget {
  const _CompactBenchmarkBar({
    required this.label,
    required this.valueText,
    required this.fraction,
    required this.highlight,
  });

  final String label;
  final String valueText;
  final double fraction;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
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
                  color: highlight ? c.label : c.secondaryLabel,
                  fontSize: 12.6,
                  fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              valueText,
              style: HigTypography.mono(
                color: highlight ? c.accent : c.tertiaryLabel,
                fontSize: 11.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 6,
            color: c.surfaceWell,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction.clamp(0.1, 1.0)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, val, _) => FractionallySizedBox(
                widthFactor: val,
                child: Container(
                  color: highlight ? c.accent : c.indigo,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniQueuePreviewRow extends StatelessWidget {
  const _MiniQueuePreviewRow({
    required this.tag,
    required this.badge,
    required this.badgeTint,
  });

  final String tag;
  final String badge;
  final Color badgeTint;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: c.separator),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              tag,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HigTypography.mono(
                color: c.label,
                fontSize: 11.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            badge,
            style: HigTypography.mono(
              color: badgeTint,
              fontSize: 10.6,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Top Bar for Public Overview & Public About screens.
class PublicTopBar extends StatelessWidget {
  const PublicTopBar({
    super.key,
    required this.activeTab,
    required this.onOverview,
    required this.onAbout,
    required this.onSignIn,
    required this.onGetStarted,
  });

  final String activeTab;
  final VoidCallback onOverview;
  final VoidCallback onAbout;
  final VoidCallback onSignIn;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final viewportW = MediaQuery.sizeOf(context).width;
    final compact = viewportW < 680;
    final horizontalPad = (viewportW * 0.04).clamp(16.0, 48.0);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: c.canvas.withValues(alpha: 0.80),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onOverview,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: AppLogo(
                            size: 34,
                            showWordmark: !compact || viewportW >= 400,
                          ),
                        ),
                      ),
                      const Spacer(),
                      _NavTabLink(
                        label: 'Overview',
                        active: activeTab == 'overview',
                        onTap: onOverview,
                      ),
                      const SizedBox(width: 4),
                      _NavTabLink(
                        label: 'About',
                        active: activeTab == 'about',
                        onTap: onAbout,
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 4),
                        _NavTabLink(
                          label: 'Credits',
                          active: false,
                          onTap: () => CreditsModal.show(context),
                        ),
                        const SizedBox(width: 10),
                        Container(width: 1, height: 18, color: c.separator),
                        const SizedBox(width: 10),
                        TextButton(
                          onPressed: onSignIn,
                          child: Text(
                            'Sign In',
                            style: TextStyle(
                              color: c.label,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      HigButton(
                        label: compact ? 'Sign In' : 'Get Started',
                        expand: false,
                        height: 36,
                        onPressed: compact ? onSignIn : onGetStarted,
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
  }
}

class _NavTabLink extends StatelessWidget {
  const _NavTabLink({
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
    return TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: active ? c.label : c.secondaryLabel,
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: active ? 16 : 0,
            height: 2,
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}
