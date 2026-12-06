import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'landing_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, this.isPublic = false});

  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(26, 30, 26, 56),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1020),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FadeSlideIn(
                  child: HigPageHeader(
                    title: 'About CattleWeight',
                    subtitle:
                        'Contactless computer-vision livestock weight estimation combining classical Digital Image Processing, anatomical pose detection, and 3D depth reconstruction.',
                  ),
                ),
                // Summary Bento Strip
                FadeSlideIn(
                  delayMs: 50,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 740;
                      final stats = [
                        HigStatCard(
                          icon: CupertinoIcons.scope,
                          tint: c.amber,
                          label: 'Sticker Detection',
                          value: '98%',
                          caption: '49 / 50 unseen test cattle',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.person_crop_rectangle,
                          tint: c.accent,
                          label: 'Pose Landmarks',
                          value: '9',
                          caption: '0.996–1.000 confidence',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.cube_box,
                          tint: c.indigo,
                          label: 'Extracted Features',
                          value: '102',
                          caption: '34 2D • 44 Pose • 24 3D',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.gauge,
                          tint: c.cyan,
                          label: 'Cross-Dataset MAE',
                          value: '21.8',
                          unit: 'kg',
                          caption: 'Unseen B4 evaluation',
                        ),
                      ];
                      if (wide) {
                        return Row(
                          children: [
                            for (var i = 0; i < stats.length; i++) ...[
                              Expanded(child: stats[i]),
                              if (i < stats.length - 1)
                                const SizedBox(width: 14),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: stats[0]),
                              const SizedBox(width: 12),
                              Expanded(child: stats[1]),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: stats[2]),
                              const SizedBox(width: 12),
                              Expanded(child: stats[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),

                // Asymmetric Bento Grid
                FadeSlideIn(
                  delayMs: 110,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 820;

                      final problemTile = BentoTile(
                        eyebrow: 'Motivation',
                        title: 'Solving Projective Scale Ambiguity',
                        subtitle:
                            'Electronic livestock weighbridges cost over \$1,500, and manual chest-girth taping stresses heavy animals. However, in a raw 2D photograph, a 110 kg calf at 2 meters and a 400 kg bull at 4 meters span the exact same pixel width.',
                        child: Text(
                          'Placing a rigid circular marker of known physical diameter on the animal’s flank establishes an exact pixel-to-centimeter scale at the cow’s true depth plane.',
                          style: TextStyle(
                            color: c.label,
                            fontSize: 13.2,
                            height: 1.45,
                          ),
                        ),
                      );

                      final gateTile = BentoTile(
                        eyebrow: 'Reliability Engineering',
                        title: 'Why Human-in-the-Loop Sticker Approval?',
                        subtitle:
                            'Because body mass is proportional to 3D volume (Weight ∝ scale³), even a small error in detected sticker radius compounds cubically.',
                        child: Text(
                          'Our fast (~0.4s) Step-1 verification ring lets the operator visually confirm sticker lock and queue multiple animals rapidly before running full 3D inference.',
                          style: TextStyle(
                            color: c.label,
                            fontSize: 13.2,
                            height: 1.45,
                          ),
                        ),
                      );

                      final pipelineTile = BentoTile(
                        eyebrow: 'End-to-End Architecture',
                        title: '6-Stage DIP & Deep Learning Pipeline',
                        child: Column(
                          children: const [
                            _StageLine(
                              numStr: '01',
                              title: 'Instance Segmentation (YOLOv8s-seg)',
                              desc:
                                  'Extracts pixel-accurate binary cow silhouette and rejects multi-animal frames.',
                            ),
                            _StageLine(
                              numStr: '02',
                              title:
                                  'Classical DIP Sticker & Crosshair Normalization',
                              desc:
                                  'HSV + CIE LAB coat-color subtraction + White Top-Hat + elliptical closing inside torso mask.',
                            ),
                            _StageLine(
                              numStr: '03',
                              title: 'Anatomical Keypoint Pose (YOLOv8s-pose)',
                              desc:
                                  'Predicts 9 skeletal landmarks mapped by canonical name to compute 8 BM + 36 KPD distances.',
                            ),
                            _StageLine(
                              numStr: '04',
                              title:
                                  'Monocular 3D Point Cloud (Depth Pro + Otsu)',
                              desc:
                                  'Back-projects masked metric depth via pinhole intrinsics with Otsu z-outlier cleaning.',
                            ),
                            _StageLine(
                              numStr: '05',
                              title: 'Shape & Boundary Descriptors (DIP)',
                              desc:
                                  'Computes Hu moments, centroid signatures, convex hull solidity, beam angles, and chain codes.',
                            ),
                            _StageLine(
                              numStr: '06',
                              title: 'NMI Feature Selection & LASSO Regression',
                              desc:
                                  'Filters informative geometric features (NMI > 0) into L1-regularized linear weight estimation.',
                            ),
                          ],
                        ),
                      );

                      final stackTile = BentoTile(
                        eyebrow: 'System Stack',
                        title: 'Unified Local & Cross-Platform',
                        subtitle:
                            'Designed to run 100% locally offline for field/university demonstrations or scale horizontally in the cloud.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: const [
                            _TechPill('OpenCV & NumPy (Classical DIP)'),
                            SizedBox(height: 8),
                            _TechPill('PyTorch • YOLOv8-seg & YOLOv8-pose'),
                            SizedBox(height: 8),
                            _TechPill('Apple Depth Pro (3D Point Cloud)'),
                            SizedBox(height: 8),
                            _TechPill('scikit-learn (NMI + LassoCV)'),
                            SizedBox(height: 8),
                            _TechPill('FastAPI + PostgreSQL 16 + JWT'),
                            SizedBox(height: 8),
                            _TechPill('Flutter Unified Web & Android'),
                          ],
                        ),
                      );

                      if (!wide) {
                        return Column(
                          children: [
                            problemTile,
                            const SizedBox(height: 14),
                            gateTile,
                            const SizedBox(height: 14),
                            pipelineTile,
                            const SizedBox(height: 14),
                            stackTile,
                          ],
                        );
                      }

                      return Column(
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: problemTile),
                                const SizedBox(width: 16),
                                Expanded(child: gateTile),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(flex: 8, child: pipelineTile),
                                const SizedBox(width: 16),
                                Expanded(flex: 4, child: stackTile),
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
    );

    if (!isPublic) return body;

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
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _StageLine extends StatelessWidget {
  const _StageLine({
    required this.numStr,
    required this.title,
    required this.desc,
  });

  final String numStr;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: c.tertiaryFill,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: c.separator),
            ),
            child: Text(
              numStr,
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 12.4,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TechPill extends StatelessWidget {
  const _TechPill(this.label);

  final String label;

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
      child: Text(
        label,
        style: TextStyle(
          color: c.label,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
