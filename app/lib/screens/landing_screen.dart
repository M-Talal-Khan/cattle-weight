import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/hig_widgets.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();

    return Scaffold(
      body: AuroraBackground(
        child: Column(
          children: [
            _PublicTopBar(
              activeTab: 'overview',
              onOverview: () {},
              onAbout: state.openPublicAbout,
              onSignIn: () => state.openAuth(register: false),
              onGetStarted: () => state.openAuth(register: true),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 44, 24, 64),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1060),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Hero Section
                          FadeSlideIn(
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.tertiaryFill,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: c.separator),
                                  ),
                                  child: Text(
                                    'PRECISION COMPUTER VISION LIVESTOCK SCALE',
                                    style: TextStyle(
                                      color: c.secondaryLabel,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 780,
                                  ),
                                  child: Text(
                                    'Estimate Cattle Weight From a Single Photograph.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 48,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -1.8,
                                      height: 1.08,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 620,
                                  ),
                                  child: Text(
                                    'Replaces bulky walk-on weighbridges with classical Digital Image Processing calibration, 9-keypoint anatomical pose, and 3D monocular depth clouds.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: c.secondaryLabel,
                                      fontSize: 16,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 10,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    HigButton(
                                      label: 'Launch Weighing Studio',
                                      icon: CupertinoIcons.arrow_right,
                                      expand: false,
                                      onPressed: () =>
                                          state.openAuth(register: false),
                                    ),
                                    HigButton(
                                      label: 'Explore Pipeline & About',
                                      secondary: true,
                                      expand: false,
                                      onPressed: state.openPublicAbout,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 56),

                          // Asymmetric Bento Grid Showcase
                          FadeSlideIn(
                            delayMs: 90,
                            child: LayoutBuilder(
                              builder: (ctx, constraints) {
                                final wide = constraints.maxWidth >= 820;
                                final tileSticker = BentoTile(
                                  eyebrow: '01 • Reference Geometry',
                                  title:
                                      '2-Step Human-in-the-Loop Sticker Calibration',
                                  subtitle:
                                      'A rigid 10 cm golden-yellow disc with a red "+" crosshair resolves projective camera-distance ambiguity. Users verify the green ring in ~0.4s before full weight estimation runs.',
                                  trailing: Text(
                                    '98%',
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -1.0,
                                    ),
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: c.tertiaryFill,
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(color: c.separator),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.scope,
                                          color: c.amber,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'HSV + CIE LAB Coat Subtraction + White Top-Hat + Crosshair Closing',
                                            style: TextStyle(
                                              color: c.secondaryLabel,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );

                                final tileQueue = BentoTile(
                                  eyebrow: '02 • Non-Blocking Workflow',
                                  title: 'Multi-Cattle Live Queue',
                                  subtitle:
                                      'Drop multiple cattle photos at once and approve their stickers back-to-back on the fly while 3D Depth Pro estimations complete asynchronously in the background.',
                                  child: Column(
                                    children: [
                                      _MiniQueuePreviewRow(
                                        tag: 'Cow #103',
                                        status: '169.1 kg ✓',
                                        done: true,
                                      ),
                                      const SizedBox(height: 8),
                                      _MiniQueuePreviewRow(
                                        tag: 'Cow #121',
                                        status: 'Estimating 3D cloud...',
                                        done: false,
                                      ),
                                    ],
                                  ),
                                );

                                final tilePose = BentoTile(
                                  eyebrow: '03 • Skeletal Landmarks',
                                  title: '9-Keypoint Pose',
                                  subtitle:
                                      'Fine-tuned YOLOv8s-pose locates withers, pin bone, shoulder, and chest/flank girths with 0.996+ confidence.',
                                  child: Text(
                                    '0.26 kg gap vs. GT landmarks',
                                    style: TextStyle(
                                      color: c.accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );

                                final tileDepth = BentoTile(
                                  eyebrow: '04 • Volumetric Width',
                                  title: '3D Point Cloud',
                                  subtitle:
                                      'Masked Apple Depth Pro back-projects barrel curvature into 3D space with Otsu z-histogram outlier removal.',
                                  child: Text(
                                    'Pinhole + Otsu 3D cleaning',
                                    style: TextStyle(
                                      color: c.accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );

                                final tileAccuracy = BentoTile(
                                  eyebrow: '05 • Validated Benchmark',
                                  title: '24.2 kg Median Error',
                                  subtitle:
                                      '102 2D/3D shape & pose descriptors filtered via Normalized Mutual Information into LASSO regression.',
                                  child: Text(
                                    'Tested across unseen cattle splits',
                                    style: TextStyle(
                                      color: c.accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );

                                if (!wide) {
                                  return Column(
                                    children: [
                                      tileSticker,
                                      const SizedBox(height: 14),
                                      tileQueue,
                                      const SizedBox(height: 14),
                                      tilePose,
                                      const SizedBox(height: 14),
                                      tileDepth,
                                      const SizedBox(height: 14),
                                      tileAccuracy,
                                    ],
                                  );
                                }

                                return Column(
                                  children: [
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(flex: 7, child: tileSticker),
                                          const SizedBox(width: 16),
                                          Expanded(flex: 5, child: tileQueue),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(flex: 4, child: tilePose),
                                          const SizedBox(width: 16),
                                          Expanded(flex: 4, child: tileDepth),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            flex: 4,
                                            child: tileAccuracy,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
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
}

class _MiniQueuePreviewRow extends StatelessWidget {
  const _MiniQueuePreviewRow({
    required this.tag,
    required this.status,
    required this.done,
  });

  final String tag;
  final String status;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: c.tertiaryFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.separator),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            tag,
            style: TextStyle(
              color: c.label,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: done ? c.label : c.secondaryLabel,
                fontSize: 12,
                fontWeight: done ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    return _PublicTopBar(
      activeTab: activeTab,
      onOverview: onOverview,
      onAbout: onAbout,
      onSignIn: onSignIn,
      onGetStarted: onGetStarted,
    );
  }
}

class _PublicTopBar extends StatelessWidget {
  const _PublicTopBar({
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
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: c.canvas.withValues(alpha: 0.72),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onOverview,
                        child: const MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: AppLogo(size: 34, showWordmark: true),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: onOverview,
                        child: Text(
                          'Overview',
                          style: TextStyle(
                            color: activeTab == 'overview'
                                ? c.label
                                : c.secondaryLabel,
                            fontSize: 13.5,
                            fontWeight: activeTab == 'overview'
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: onAbout,
                        child: Text(
                          'About',
                          style: TextStyle(
                            color: activeTab == 'about'
                                ? c.label
                                : c.secondaryLabel,
                            fontSize: 13.5,
                            fontWeight: activeTab == 'about'
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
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
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 36,
                        child: HigButton(
                          label: 'Get Started',
                          expand: false,
                          onPressed: onGetStarted,
                        ),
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
