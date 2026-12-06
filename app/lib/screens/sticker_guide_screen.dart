import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';

class StickerGuideScreen extends StatelessWidget {
  const StickerGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 36, 32, 64),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FadeSlideIn(
                  child: HigPageHeader(
                    eyebrow: 'Calibration Geometry & Field Standard',
                    title: 'Reference Sticker Guide',
                    subtitle:
                        'How our rigid circular marker resolves camera-distance ambiguity and anchors true physical scale.',
                  ),
                ),
                // Summary Cards Row (present on every page!)
                FadeSlideIn(
                  delayMs: 60,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 740;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.resize,
                          tint: c.accent,
                          label: 'Target Diameter',
                          value: '20.0',
                          unit: 'cm',
                          caption: 'Recommended field disc',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.sun_max_fill,
                          tint: c.amber,
                          label: 'Surface Hue',
                          value: 'Golden',
                          caption: 'Shade-tolerant dark yellow',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.layers_alt_fill,
                          tint: c.indigo,
                          label: 'Backing Substrate',
                          value: 'Rigid',
                          caption: 'Zero flank curvature warp',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.plus_circle_fill,
                          tint: c.red,
                          label: 'Center Reticle',
                          value: 'Red +',
                          caption: 'Auto-bridged by DIP closing',
                        ),
                      ];
                      if (wide) {
                        return Row(
                          children: [
                            for (var i = 0; i < cards.length; i++) ...[
                              Expanded(child: cards[i]),
                              if (i < cards.length - 1)
                                const SizedBox(width: 14),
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
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delayMs: 120,
                  child: HigSection(
                    header: 'Visual Calibration Disc Blueprint',
                    padding: const EdgeInsets.all(24),
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFEAB308),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: c.amber.withValues(alpha: 0.45),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: CustomPaint(painter: _CrosshairDiscPainter()),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '20.0 cm Rigid Dark-Yellow Disc + Red Crosshair',
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Because cattle mass scales cubically with linear scale (Weight ∝ s³), a 20.0 cm rigid disc mounted on stiff card, PVC, or foam board minimizes pixel-boundary error and prevents cylindrical flank bending — preserving a true 1:1 circular projection.',
                                  style: TextStyle(
                                    color: c.secondaryLabel,
                                    fontSize: 15.5,
                                    height: 1.58,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delayMs: 170,
                  child: HigSection(
                    header: 'Field Photography Protocol',
                    children: [
                      HigRow(
                        icon: CupertinoIcons.camera_viewfinder,
                        iconTint: c.accent,
                        title: '1. Stand 3–5 Meters Perpendicular',
                        subtitle:
                            'Frame the entire side profile horizontally so head, hooves, withers, and pin bone are clearly visible.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.scope,
                        iconTint: c.amber,
                        title: '2. Place Disc on Mid-Barrel / Ribcage',
                        subtitle:
                            'Position the rigid disc flat against the side facing the lens so it sits at the animal’s true depth plane.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.checkmark_seal_fill,
                        iconTint: c.cyan,
                        title: '3. Approve Step-1 Dimension Ring',
                        subtitle:
                            'Verify the detected ring in "Calculating dimensions..." before running 3D Depth Pro + LASSO estimation.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CrosshairDiscPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFDC2626)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx - 34, cy), Offset(cx + 34, cy), p);
    canvas.drawLine(Offset(cx, cy - 34), Offset(cx, cy + 34), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
