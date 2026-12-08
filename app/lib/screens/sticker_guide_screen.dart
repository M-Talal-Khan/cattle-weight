import 'package:flutter/cupertino.dart';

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
                    eyebrow: 'Field & Sticker Handbook',
                    title: 'Reference Sticker & Photo Guide',
                    subtitle:
                        'How to build a matte yellow reference sticker with a dark isolation border — and shoot clean shade photos against a contrasting wall.',
                  ),
                ),
                // Summary Cards Row
                FadeSlideIn(
                  delayMs: 60,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 740;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.resize,
                          tint: c.accent,
                          label: 'Yellow Disc',
                          value: '20.0',
                          unit: 'cm',
                          caption: 'Or any saved custom size',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.square_fill_on_circle_fill,
                          tint: c.amber,
                          label: 'Black Backing',
                          value: 'Larger',
                          caption: 'Black circle or square border',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.sparkles,
                          tint: c.indigo,
                          label: 'Paper Finish',
                          value: 'Matte',
                          caption: 'Non-reflective surface',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.cloud_sun_fill,
                          tint: c.cyan,
                          label: 'Lighting',
                          value: 'Shade',
                          caption: 'No sun glare or night flash',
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
                  delayMs: 110,
                  child: HigSection(
                    header: 'Visual Calibration Disc Blueprint',
                    padding: const EdgeInsets.all(24),
                    children: [
                      LayoutBuilder(
                        builder: (ctx, cns) {
                          final stacked = cns.maxWidth < 580;
                          final blueprint = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Larger black rigid square backing + 20 cm matte yellow disc
                              Container(
                                width: 138,
                                height: 138,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF141518),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: c.separator,
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 96,
                                    height: 96,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFEAB308),
                                    ),
                                    child: CustomPaint(
                                      painter: _CrosshairDiscPainter(),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              // Larger black circle option
                              Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF141518),
                                  border: Border.all(
                                    color: c.separator,
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 92,
                                    height: 92,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFEAB308),
                                    ),
                                    child: CustomPaint(
                                      painter: _CrosshairDiscPainter(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );

                          final copy = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Matte 20.0 cm Yellow Circle + Larger Black Border',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Glue or mount a matte (non-reflective) 20.0 cm golden-yellow circle onto a larger matte black circle or black square (around 26–30 cm) on stiff card, PVC, or foam board. The dark border separates the yellow rim cleanly from white, cream, or spotted cattle hide so fur never blends into the detected sticker circle — and stiff backing stops the sticker from curving around the ribcage.',
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 15,
                                  height: 1.58,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Tip: Measure the inner yellow circle diameter (not the outer black border). If you build a custom diameter (e.g. 12 cm or 15 cm), tap "Other size…" in Weigh Cattle to save and reuse it all session.',
                                style: TextStyle(
                                  color: c.accent,
                                  fontSize: 13.8,
                                  fontWeight: FontWeight.w600,
                                  height: 1.48,
                                ),
                              ),
                            ],
                          );

                          if (stacked) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(child: blueprint),
                                const SizedBox(height: 20),
                                copy,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              blueprint,
                              const SizedBox(width: 26),
                              Expanded(child: copy),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delayMs: 150,
                  child: HigSection(
                    header: 'How to Make Your Sticker',
                    children: [
                      HigRow(
                        icon: CupertinoIcons.sparkles,
                        iconTint: c.amber,
                        title: '1. Use Matte, Non-Reflective Yellow Material',
                        subtitle:
                            'Use matte cardstock, chart paper, or matte paint — avoid glossy laminated stickers or shiny tape that reflect white light and break circle detection.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.square_fill_on_circle_fill,
                        iconTint: c.accent,
                        title:
                            '2. Add a Larger Black Circle or Black Square Behind It',
                        subtitle:
                            'Place a matte black circle or square (3–5 cm wider all around) directly behind the yellow circle so patterned, light, or spotted fur is never merged into the yellow edge.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.layers_alt_fill,
                        iconTint: c.indigo,
                        title: '3. Keep the Backing Rigid & Flat',
                        subtitle:
                            'Mount both layers on stiff cardboard, PVC sheet, or foam board so the disc stays completely flat on the ribcage instead of bending into an oval.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delayMs: 190,
                  child: HigSection(
                    header: 'Lighting, Background & Camera Rules',
                    children: [
                      HigRow(
                        icon: CupertinoIcons.cloud_sun_fill,
                        iconTint: c.cyan,
                        title: '1. Stand in Full Open Shade (No Direct Sunlight)',
                        subtitle:
                            'Keep the animal completely in a shaded area without direct sunlight hitting the coat or sticker. Harsh sun creates glare and shifts yellow thresholds, hurting sticker detection.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.moon_stars_fill,
                        iconTint: c.red,
                        title: '2. Avoid Night Photos with Flash Shadows',
                        subtitle:
                            'Do not rely on night camera flash against close surfaces — hard dark shadows of the cow bleed into the leg and rear contours (silhouette bleeding) and make flash hotspots on the sticker.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.rectangle_on_rectangle_angled,
                        iconTint: c.accent,
                        title: '3. Use a Clean, Contrasting Solid Wall Behind',
                        subtitle:
                            'Photograph the animal in front of a plain, contrasting wall whenever possible (a darker wall for white/spotted cattle, or a light clean wall for dark cattle) instead of busy barns or cluttered fences.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.person_2_fill,
                        iconTint: c.amber,
                        title: '4. No Other Cattle in the Background',
                        subtitle:
                            'Make sure no other cows, calves, or herd mates appear behind or beside the animal in frame so only one clean silhouette is segmented.',
                      ),
                      HigRow(
                        icon: CupertinoIcons.camera_viewfinder,
                        iconTint: c.indigo,
                        title: '5. Snap Level Side View (3 to 5 Meters Away)',
                        subtitle:
                            'Keep the camera waist-to-chest high facing the side cleanly with the entire animal from nose to hooves visible, then confirm the green circle before running weight estimation.',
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
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx - 26, cy), Offset(cx + 26, cy), p);
    canvas.drawLine(Offset(cx, cy - 26), Offset(cx, cy + 26), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
