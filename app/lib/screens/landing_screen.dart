import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/cow_scan_slider.dart';
import '../widgets/hig_widgets.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  bool _fieldStandard20Cm = true;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final horizontalPad = (viewportW * 0.045).clamp(22.0, 56.0);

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
                  viewportW >= 960 ? 64 : 36,
                  horizontalPad,
                  88,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1340),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // =================================================
                          // 1. SPACIOUS EDITORIAL HERO WITH COWSCANSLIDER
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
                                final heroSlider = _buildHeroSliderCard(c);

                                if (!isDesktop) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      heroCopy,
                                      const SizedBox(height: 40),
                                      heroSlider,
                                    ],
                                  );
                                }

                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(flex: 6, child: heroCopy),
                                    const SizedBox(width: 48),
                                    Expanded(flex: 6, child: heroSlider),
                                  ],
                                );
                              },
                            ),
                          ),

                          SizedBox(height: viewportW >= 960 ? 92 : 60),

                          // Spacious Editorial Section Header
                          FadeSlideIn(
                            delayMs: 60,
                            child: const _EditorialSectionDivider(
                              index: 'CORE CAPABILITIES // 01–05',
                              title:
                                  'Built around optical scale calibration, skeletal pose, and non-blocking field execution.',
                            ),
                          ),
                          const SizedBox(height: 36),

                          // =================================================
                          // 2. SPACIOUS ASYMMETRIC BENTO GRID (GENEROUS GUTTERS)
                          // =================================================
                          FadeSlideIn(
                            delayMs: 100,
                            child: LayoutBuilder(
                              builder: (ctx, constraints) {
                                final isDesktop = constraints.maxWidth >= 960;
                                final isTablet = constraints.maxWidth >= 680;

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
                                      const SizedBox(height: 22),
                                      tileDipLock,
                                      const SizedBox(height: 22),
                                      tileAsyncQueue,
                                      const SizedBox(height: 22),
                                      tileDepthCloud,
                                      const SizedBox(height: 22),
                                      tilePoseBenchmark,
                                    ],
                                  );
                                }

                                if (!isDesktop) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      tileCalibration,
                                      const SizedBox(height: 24),
                                      IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              flex: 5,
                                              child: tileDipLock,
                                            ),
                                            const SizedBox(width: 24),
                                            Expanded(
                                              flex: 7,
                                              child: tileAsyncQueue,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      tileDepthCloud,
                                      const SizedBox(height: 24),
                                      tilePoseBenchmark,
                                    ],
                                  );
                                }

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
                                            flex: 7,
                                            child: tileCalibration,
                                          ),
                                          const SizedBox(width: 26),
                                          Expanded(
                                            flex: 5,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                tileDipLock,
                                                const SizedBox(height: 26),
                                                Expanded(child: tileAsyncQueue),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 26),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            flex: 5,
                                            child: tileDepthCloud,
                                          ),
                                          const SizedBox(width: 26),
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

                          const SizedBox(height: 44),

                          // =================================================
                          // 3. FULL-WIDTH STUDIO CALLOUT BANNER
                          // =================================================
                          FadeSlideIn(
                            delayMs: 150,
                            child: _buildFullWidthStudioBanner(
                              context,
                              c,
                              state,
                            ),
                          ),

                          const SizedBox(height: 40),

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
    final headlineSize = isDesktop ? 56.0 : 40.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MonoTag(
          text: 'COMPUTER VISION LIVESTOCK BIOMETRY',
          tint: c.accent,
          dotColor: c.accent,
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Text(
            'Estimate Cattle Weight From a Single Photograph.',
            style: HigTypography.display(
              color: c.label,
              fontSize: headlineSize,
              letterSpacing: isDesktop ? -2.0 : -1.4,
              height: 1.08,
            ),
          ),
        ),
        const SizedBox(height: 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 590),
          child: Text(
            'Replaces walk-on weighbridges with a 20 cm reference marker, 9-landmark skeletal pose estimation, and monocular 3D point-cloud reconstruction.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: isDesktop ? 18.0 : 16.5,
              height: 1.62,
            ),
          ),
        ),
        const SizedBox(height: 34),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            HigButton(
              label: 'Launch Weighing Studio',
              trailingIcon: CupertinoIcons.arrow_right,
              accentFill: !c.isDark,
              expand: false,
              height: 52,
              onPressed: () => state.openAuth(register: false),
            ),
            HigButton(
              label: 'Explore Methodology',
              icon: CupertinoIcons.book,
              secondary: true,
              expand: false,
              height: 52,
              onPressed: state.openPublicAbout,
            ),
          ],
        ),
        const SizedBox(height: 42),
        Wrap(
          spacing: 36,
          runSpacing: 18,
          children: const [
            _HeroTelemetryCell(
              value: '4,548',
              unit: 'FRAMES',
              caption: 'Validated corpus',
            ),
            _HeroTelemetryCell(
              value: '98.0%',
              unit: 'LOCK',
              caption: 'Sticker detection',
            ),
            _HeroTelemetryCell(
              value: '102',
              unit: 'FEATURES',
              caption: '2D + 3D + Pose',
            ),
            _HeroTelemetryCell(
              value: '21.8',
              unit: 'KG MAE',
              caption: 'Cross-herd LASSO',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroSliderCard(HigColors c) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.cardSolid,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: c.separator),
        boxShadow: c.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x120F172A),
                  blurRadius: 32,
                  offset: Offset(0, 14),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CowScanSlider(),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Drag slider to compare raw photo vs. AI silhouette & marker lock',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 13.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'INTERACTIVE',
                  style: HigTypography.mono(
                    color: c.accent,
                    fontSize: 11.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalibrationAnchorTile(HigColors c) {
    final diamCm = _fieldStandard20Cm ? 20.0 : 4.4;
    final approxRadiusPx = _fieldStandard20Cm ? 84.0 : 18.5;
    final onePxVolErrorPct =
        ((math.pow((approxRadiusPx + 1.0) / approxRadiusPx, 3) - 1.0) * 100.0);

    return BentoTile(
      monoIndex: '01 // PROJECTIVE SCALE CALIBRATION',
      title: 'Two-Stage Human-Verified Reference Geometry',
      subtitle:
          'Single-view cameras lose true distance: a 400 kg cow at 5 m spans the same pixels as a 200 kg calf at 3.5 m. Because weight scales cubically with linear scale (W ∝ s³), our ~0.4 s Step-1 check verifies your circular marker before running 3D compute.',
      accentTopRule: true,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: c.surfaceWell,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.separator),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'COMPARE MARKER DIAMETER STANDARD',
                  style: HigTypography.mono(
                    color: c.secondaryLabel,
                    fontSize: 11.5,
                    letterSpacing: 0.6,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    _InlineToggleChip(
                      label: 'Ø 20.0 cm Field Disc',
                      active: _fieldStandard20Cm,
                      onTap: () => setState(() => _fieldStandard20Cm = true),
                    ),
                    _InlineToggleChip(
                      label: 'Ø 4.4 cm Dataset',
                      active: !_fieldStandard20Cm,
                      onTap: () => setState(() => _fieldStandard20Cm = false),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 32,
              runSpacing: 14,
              children: [
                _SpecMetric(
                  label: 'MARKER DIAMETER',
                  value: '${diamCm.toStringAsFixed(1)} cm',
                  accent: c.amber,
                ),
                _SpecMetric(
                  label: 'RADIUS @ 3.8M',
                  value: '${approxRadiusPx.toStringAsFixed(1)} px',
                  accent: c.label,
                ),
                _SpecMetric(
                  label: '±1 PX VOLUME DRIFT',
                  value: '±${onePxVolErrorPct.toStringAsFixed(1)}%',
                  accent: _fieldStandard20Cm ? c.accent : c.red,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _fieldStandard20Cm
                  ? 'A rigid 20.0 cm disc reduces single-pixel edge sensitivity to just ±3.6% and stays flat against curved flanks.'
                  : '4.4 cm dataset stickers are supported natively — and you can switch cm on any uploaded photo in memory without re-uploading.',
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
  }

  Widget _buildDipLockTile(HigColors c) {
    return BentoTile(
      monoIndex: '02 // CLASSICAL DIP DETECTOR',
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
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.6,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  '49 / 50 unseen cattle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HigTypography.mono(
                    color: c.accent,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'HSV + CIE LAB coat subtraction and morphological closing lock markers across dark shadows and red "+" crosshairs.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 15,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueTile(HigColors c) {
    return BentoTile(
      monoIndex: '03 // NON-BLOCKING BATCH QUEUE',
      title: 'Bounded Multi-Cow FIFO Queue',
      subtitle:
          'Queue 10+ cattle at once in a scrollable rail, verify stickers on the fly, and adjust cm live without re-uploading.',
      child: Column(
        children: [
          _MiniQueuePreviewRow(
            tag: '103_s_169_F.jpg',
            badge: '169.4 kg ✓',
            badgeTint: c.accent,
          ),
          const SizedBox(height: 10),
          _MiniQueuePreviewRow(
            tag: '121_s_194_F.jpg',
            badge: 'ESTIMATING 3D',
            badgeTint: c.amber,
          ),
          const SizedBox(height: 10),
          _MiniQueuePreviewRow(
            tag: '148_s_212_M.jpg',
            badge: 'QUEUED · FIFO',
            badgeTint: c.secondaryLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildDepthCloudTile(HigColors c) {
    return BentoTile(
      monoIndex: '04 // VOLUMETRIC RECONSTRUCTION',
      title: 'Masked 3D Point Cloud',
      subtitle:
          '2D side silhouettes cannot measure chest width. Masking background clutter before Apple Depth Pro inference recovers true 3D barrel curvature.',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.surfaceWell,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.separator),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'X = (u − cₓ)·Z / f   ·   Y = (v − cᵧ)·Z / f',
              style: HigTypography.mono(
                color: c.accent,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Otsu z-histogram thresholding strips boundary bleed before computing 3D convex-hull volume, surface area, and PCA axes.',
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 14.5,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPoseBenchmarkTile(HigColors c, AppState state) {
    return BentoTile(
      monoIndex: '05 // ANATOMICAL POSE & VALIDATION',
      title: '9-Keypoint Skeleton & Cross-Herd Accuracy',
      subtitle:
          'Fine-tuned YOLOv8s-pose achieves 0.996–1.000 landmark confidence (only 0.26 kg MAE gap vs. manual ground-truth keypoints).',
      trailing: TextButton(
        onPressed: state.openPublicAbout,
        child: Text(
          'Full Monograph →',
          style: HigTypography.mono(color: c.accent, fontSize: 12),
        ),
      ),
      child: Column(
        children: const [
          _CompactBenchmarkBar(
            label: 'B3 Test Split · Random Forest (98 NMI features)',
            valueText: '21.56 kg MAE',
            fraction: 21.56 / 28.0,
            highlight: true,
          ),
          SizedBox(height: 16),
          _CompactBenchmarkBar(
            label: 'B4 Unseen Cross-Dataset Herd · LASSO Regression',
            valueText: '21.80 kg MAE',
            fraction: 21.80 / 28.0,
            highlight: true,
          ),
          SizedBox(height: 16),
          _CompactBenchmarkBar(
            label: 'Published Reference Baseline (Rozendo et al., 2025)',
            valueText: '25.45 kg B3 · 24.56 kg B4',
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
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 32),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 24,
        runSpacing: 20,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'READY FOR LIVE CALIBRATION',
                  style: HigTypography.mono(
                    color: c.accent,
                    fontSize: 12,
                    letterSpacing: 0.85,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Test 50 unseen B3 cattle frames or upload field photographs in the Studio.',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Includes per-photo live sticker cm switching, 9-point pose overlays, and longitudinal ear-tag records.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 15.5,
                    height: 1.5,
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
                label: 'Read About & Methodology',
                secondary: true,
                expand: false,
                onPressed: state.openPublicAbout,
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
    );
  }

  Widget _buildEditorialFooter(
    BuildContext context,
    HigColors c,
    AppState state,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 10,
        children: [
          Text(
            'Developed by Muhammad Talal Khan  ·  Digital Image Processing & Computer Vision',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14,
            ),
          ),
          Wrap(
            spacing: 18,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: state.openPublicAbout,
                child: Text(
                  'About & Architecture',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                ),
              ),
              TextButton.icon(
                onPressed: () => CreditsModal.show(context),
                icon: Icon(
                  CupertinoIcons.doc_text,
                  size: 15,
                  color: c.secondaryLabel,
                ),
                label: Text(
                  'Dataset & Paper Credits (CC BY 4.0)',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              unit,
              style: HigTypography.mono(
                color: c.accent,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          style: TextStyle(color: c.secondaryLabel, fontSize: 13.5),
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
                fontSize: 12,
                letterSpacing: 0.85,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: Container(height: 1, color: c.separator)),
          ],
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.85,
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
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: active ? c.accentSubtle : c.cardSolid,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? c.accent : c.separator,
            ),
          ),
          child: Text(
            label,
            style: HigTypography.mono(
              color: active ? c.accent : c.secondaryLabel,
              fontSize: 11.8,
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
            fontSize: 11,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: HigTypography.mono(
            color: accent,
            fontSize: 19,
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
                  fontSize: 14.5,
                  fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              valueText,
              style: HigTypography.mono(
                color: highlight ? c.accent : c.tertiaryLabel,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 7,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(11),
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
                fontSize: 12.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            badge,
            style: HigTypography.mono(
              color: badgeTint,
              fontSize: 11.5,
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
    final horizontalPad = (viewportW * 0.045).clamp(18.0, 56.0);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: c.canvas.withValues(alpha: 0.88),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onOverview,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: AppLogo(
                            size: 36,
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
                      const SizedBox(width: 6),
                      _NavTabLink(
                        label: 'About',
                        active: activeTab == 'about',
                        onTap: onAbout,
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 6),
                        _NavTabLink(
                          label: 'Credits',
                          active: false,
                          onTap: () => CreditsModal.show(context),
                        ),
                        const SizedBox(width: 12),
                        Container(width: 1, height: 20, color: c.separator),
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: onSignIn,
                          child: Text(
                            'Sign In',
                            style: TextStyle(
                              color: c.label,
                              fontSize: 14.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 10),
                      HigButton(
                        label: compact ? 'Sign In' : 'Get Started',
                        accentFill: !c.isDark,
                        expand: false,
                        height: 40,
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: active ? c.label : c.secondaryLabel,
              fontSize: 14.8,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: active ? 18 : 0,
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
