import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import '../widgets/weight_dialogs.dart';
import 'animal_detail_screen.dart';

enum _GuideTab { sticker, tape }

class StickerGuideScreen extends StatefulWidget {
  const StickerGuideScreen({super.key});

  @override
  State<StickerGuideScreen> createState() => _StickerGuideScreenState();
}

class _StickerGuideScreenState extends State<StickerGuideScreen> {
  _GuideTab _tab = _GuideTab.sticker;
  double? _tapeCalculatedKg;
  String? _tapeSummary;

  Future<void> _saveTapeWeightToHerd() async {
    final kg = _tapeCalculatedKg;
    if (kg == null) return;
    final state = context.read<AppState>();
    final defaultAnimalId = state.activeHerdAnimals.isNotEmpty
        ? state.activeHerdAnimals.first.id
        : null;
    await _showSaveCalculatedTapeDialog(
      context,
      calculatedKg: kg,
      tapeSummary: _tapeSummary ?? 'Tape Formula',
      defaultAnimalId: defaultAnimalId,
    );
  }

  Future<void> _showSaveCalculatedTapeDialog(
    BuildContext context, {
    required double calculatedKg,
    required String tapeSummary,
    int? defaultAnimalId,
  }) async {
    final state = context.read<AppState>();
    final unit = state.weightUnit;
    int? chosenAnimalId = defaultAnimalId;
    var selectedDate = DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            final c = HigColors.of(ctx);
            final liveAnimals = ctx.watch<AppState>().animals;
            final dateLabel =
                '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
            return AlertDialog(
              backgroundColor: c.cardSolid,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Save Tape Weight to Herd'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: c.accentSubtle,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            unit.formatKg(calculatedKg),
                            style: TextStyle(
                              color: c.label,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tapeSummary,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 12.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int?>(
                            initialValue: chosenAnimalId,
                            dropdownColor: c.cardSolid,
                            decoration: const InputDecoration(
                              labelText: 'Cattle Ear Tag',
                              prefixIcon: Icon(CupertinoIcons.tag, size: 16),
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Unlinked (Quick Record)'),
                              ),
                              for (final a in liveAnimals)
                                DropdownMenuItem<int?>(
                                  value: a.id,
                                  child: Text(a.tag),
                                ),
                            ],
                            onChanged: (v) =>
                                setLocal(() => chosenAnimalId = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Create new ear tag',
                          style: IconButton.styleFrom(
                            backgroundColor: c.surfaceWell,
                          ),
                          onPressed: () async {
                            final created = await showAnimalProfileFormDialog(
                              ctx,
                              allowInitialWeight: false,
                            );
                            if (created != null) {
                              setLocal(() => chosenAnimalId = created.id);
                            }
                          },
                          icon: Icon(
                            CupertinoIcons.plus,
                            size: 18,
                            color: c.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 1)),
                        );
                        if (picked != null) {
                          setLocal(() {
                            selectedDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              selectedDate.hour,
                              selectedDate.minute,
                            );
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceWell,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.calendar,
                              size: 16,
                              color: c.accent,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'Date: $dateLabel',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'Change',
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 12.6,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final rec = await state.addManualMeasurement(
                      animalId: chosenAnimalId,
                      weightKg: calculatedKg,
                      notes: tapeSummary,
                      recordedAt: selectedDate,
                    );
                    if (rec != null && ctx.mounted) {
                      Navigator.pop(ctx, true);
                    }
                  },
                  child: const Text('Save Weight'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tape-measured weight saved to your herd.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 16.0 : 32.0;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        isMobile ? 18 : 36,
        horizontalPad,
        64,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FadeSlideIn(
                  child: HigPageHeader(
                    eyebrow: 'Field Weighing Handbook',
                    title: 'Reference Sticker & Photo Guide',
                    subtitle:
                        'Complete field handbook for contactless yellow-sticker photography, bent-sticker alignment, and chest tape-measure weighing.',
                  ),
                ),

                // Top Method Switcher: Photo Sticker Guide vs Tape Measure Guide
                SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<_GuideTab>(
                    groupValue: _tab,
                    thumbColor: c.accent,
                    backgroundColor: c.surfaceWell,
                    children: {
                      _GuideTab.sticker: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 8,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Photo Sticker Method',
                            style: TextStyle(
                              color: _tab == _GuideTab.sticker
                                  ? Colors.white
                                  : c.label,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      _GuideTab.tape: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 8,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Tape Measure Method',
                            style: TextStyle(
                              color: _tab == _GuideTab.tape
                                  ? Colors.white
                                  : c.label,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    },
                    onValueChanged: (v) {
                      if (v != null) setState(() => _tab = v);
                    },
                  ),
                ),
                const SizedBox(height: 22),

                if (_tab == _GuideTab.sticker)
                  ..._buildStickerGuideSections(c)
                else
                  ..._buildTapeGuideSections(c, state),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildStickerGuideSections(HigColors c) {
    return [
      FadeSlideIn(
        delayMs: 40,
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
                icon: CupertinoIcons.layers_alt_fill,
                tint: c.amber,
                label: 'Rigid Backing',
                value: 'Stiff Card',
                caption: 'Stays flat on the side',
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
      ),
      const SizedBox(height: 24),
      FadeSlideIn(
        delayMs: 80,
        child: HigSection(
          header: 'Visual Calibration Disc Blueprint',
          padding: const EdgeInsets.all(24),
          children: [
            LayoutBuilder(
              builder: (ctx, cns) {
                final stacked = cns.maxWidth < 580;
                final blueprint = Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEAB308),
                    border: Border.all(color: c.separator, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: c.amber.withValues(alpha: 0.35),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: CustomPaint(painter: _CrosshairDiscPainter()),
                );

                final copy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Matte 20.0 cm Golden-Yellow Disc + Red Crosshair',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Cut or print a matte (non-reflective) 20.0 cm golden-yellow circle mounted flat onto stiff cardboard, PVC, or foam board. Stiff backing keeps the disc from curving around the ribcage so the camera sees an exact 1:1 circular projection.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 15,
                        height: 1.58,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tip: If your sticker ever bends or tilts on the cow, use the optional "Adjust Circle by Hand" tool during confirmation — keep the green ring a true circle and size it so the sticker touches the circle at a minimum of two opposite points.',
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

      // Bent Sticker Two-Opposite-Point Geometric Rule Card
      FadeSlideIn(
        delayMs: 110,
        child: HigSection(
          header: 'Optional Manual Adjustment — Bent Sticker Rule',
          padding: const EdgeInsets.all(22),
          children: [
            LayoutBuilder(
              builder: (ctx, cns) {
                final stacked = cns.maxWidth < 560;
                final diagram = SizedBox(
                  width: 132,
                  height: 112,
                  child: CustomPaint(
                    painter: _BentStickerOppositePointsPainter(colors: c),
                  ),
                );
                final explanation = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Touch at Minimum Two Opposite Points (True Circle)',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'When a soft sticker curves over the ribcage or faces the camera at a slight angle, one direction looks squeezed into an oval while the unbent span keeps its true physical diameter. Keep the green calibration tool a true circle and adjust its position and size until the sticker\'s outer border touches the circle at a minimum of two opposite points across its widest span.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 14.3,
                        height: 1.54,
                      ),
                    ),
                  ],
                );
                if (stacked) {
                  return Column(
                    children: [
                      diagram,
                      const SizedBox(height: 14),
                      explanation,
                    ],
                  );
                }
                return Row(
                  children: [
                    diagram,
                    const SizedBox(width: 22),
                    Expanded(child: explanation),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FadeSlideIn(
        delayMs: 140,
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
              icon: CupertinoIcons.layers_alt_fill,
              iconTint: c.indigo,
              title: '2. Keep the Sticker Rigid & Flat (Same Edge Size)',
              subtitle:
                  'Trim the stiff cardboard, PVC, or foam backing cleanly flush with the yellow circle so it sits flat on the ribcage without bending into an oval.',
            ),
            HigRow(
              icon: CupertinoIcons.plus_circle_fill,
              iconTint: c.red,
              title: '3. Add a Crisp Thin Center Mark (+)',
              subtitle:
                  'Optional thin crosshair lines help aim the sticker flat on the animal’s mid-ribcage facing the camera squarely.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FadeSlideIn(
        delayMs: 170,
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
                  'Do not rely on night camera flash against close surfaces — hard dark shadows of the cow bleed into the leg and rear contours and make flash hotspots on the sticker.',
            ),
            HigRow(
              icon: CupertinoIcons.rectangle_on_rectangle_angled,
              iconTint: c.accent,
              title: '3. Use a Clean, Contrasting Solid Wall Behind',
              subtitle:
                  'Photograph the animal in front of a plain, contrasting wall whenever possible instead of busy barns or cluttered fences.',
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
    ];
  }

  List<Widget> _buildTapeGuideSections(HigColors c, AppState state) {
    final unit = state.weightUnit;
    return [
      // 1. Visual Diagram + Formula Explanation
      FadeSlideIn(
        delayMs: 40,
        child: BentoTile(
          eyebrow: 'Schaeffer\'s Livestock Tape Method',
          title: 'How to Weigh Cattle With an Ordinary Measuring Tape',
          subtitle:
              'When you want a physical hands-on weight check without an expensive walk-on cattle scale, two simple tape measurements estimate live weight within roughly ±5–8%.',
          child: LayoutBuilder(
            builder: (ctx, cns) {
              final wide = cns.maxWidth >= 760;
              final diagramBox = Container(
                height: 215,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: CustomPaint(
                  painter: _CowTapeDiagramPainter(colors: c),
                  child: const SizedBox.expand(),
                ),
              );

              final formulaBox = Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Schaeffer\'s Formula',
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Weight (lb) = (Heart Girth² × Body Length) ÷ 300',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'In centimeters: Weight (kg) ≈ (Girth_cm² × Length_cm) ÷ 10,838',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '• Line A — Heart Girth: Full circumference loop wrapped vertically around the chest right behind the front legs and elbows.\n'
                      '• Line B — Body Length: Straight distance from the front point of the shoulder to the rear pin bone beside the tailhead.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 13.6,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              );

              if (!wide) {
                return Column(
                  children: [
                    diagramBox,
                    const SizedBox(height: 14),
                    formulaBox,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: diagramBox),
                  const SizedBox(width: 18),
                  Expanded(flex: 6, child: formulaBox),
                ],
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 22),

      // 2. Built-in Interactive Tape Calculator + 1-Tap Save to Herd
      FadeSlideIn(
        delayMs: 80,
        child: BentoTile(
          eyebrow: 'Interactive Calculator',
          title: 'Calculate & Save Tape Weight (${unit.symbol})',
          subtitle:
              'Enter your tape readings in centimeters or inches — KiloMoo computes Schaeffer\'s formula automatically and lets you save it directly to an animal profile.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TapeFormulaCalculatorCard(
                unit: unit,
                onCalculatedKg: (kg, summary) {
                  setState(() {
                    _tapeCalculatedKg = kg;
                    _tapeSummary = summary;
                  });
                },
              ),
              if (_tapeCalculatedKg != null) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: HigButton(
                    label:
                        'Save ${unit.formatKg(_tapeCalculatedKg!)} to My Herd',
                    icon: CupertinoIcons.plus_circle_fill,
                    expand: false,
                    onPressed: _saveTapeWeightToHerd,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 22),

      // 3. Step-by-Step Tape Rules
      FadeSlideIn(
        delayMs: 120,
        child: HigSection(
          header: 'Four Rules for Accurate Tape Readings',
          children: [
            HigRow(
              icon: CupertinoIcons.person_crop_square,
              iconTint: c.accent,
              title: '1. Stand Level With Head in Natural Position',
              subtitle:
                  'Have the animal stand squarely on level ground. A lowered head expands the chest slightly; a twisted body shortens or stretches the shoulder-to-pin span.',
            ),
            HigRow(
              icon: CupertinoIcons.wind,
              iconTint: c.cyan,
              title: '2. Read Heart Girth Right After the Animal Exhales',
              subtitle:
                  'Pass a cloth or fiberglass tape vertically behind the forelegs and hump/withers. Pull snug enough to flatten loose hair without denting the skin.',
            ),
            HigRow(
              icon: CupertinoIcons.resize_h,
              iconTint: c.amber,
              title: '3. Measure Front Shoulder Point to Rear Pin Bone',
              subtitle:
                  'Feel for the firm bony point at the front of the shoulder (not the neck) and stretch straight back to the bony pin point beside the base of the tail.',
            ),
            HigRow(
              icon: CupertinoIcons.arrow_2_circlepath,
              iconTint: c.indigo,
              title: '4. Adjust Divisor for Very Fat or Lean Stock',
              subtitle:
                  'Standard cattle use ÷300 (inches). Deep, heavily finished bulls carry ~5% more mass (÷285), while lean young stock or narrow frames carry ~5% less (÷315).',
            ),
          ],
        ),
      ),
    ];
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

/// Visualizes a bent/tilted yellow sticker (oval) inside a true green circle,
/// highlighting the two opposite tangent contact points across the true diameter.
class _BentStickerOppositePointsPainter extends CustomPainter {
  _BentStickerOppositePointsPainter({required this.colors});

  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const radius = 42.0;

    // Foreshortened/bent yellow sticker (oval: full vertical diameter, compressed horizontal)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.28);
    final ovalRect = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 1.28,
      height: radius * 2.0,
    );
    canvas.drawOval(ovalRect, Paint()..color = const Color(0xFFEAB308));

    // True geometric green circle touching at top and bottom opposite points
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = const Color(0xFF22C55E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Highlight the two opposite touch points
    final dotPaint = Paint()..color = colors.red;
    final ringPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final pt in [const Offset(0, -radius), const Offset(0, radius)]) {
      canvas.drawCircle(pt, 5.2, dotPaint);
      canvas.drawCircle(pt, 5.2, ringPaint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BentStickerOppositePointsPainter oldDelegate) =>
      false;
}

/// Clean anatomical diagram illustrating Heart Girth (A) and Body Length (B) on a cow.
class _CowTapeDiagramPainter extends CustomPainter {
  _CowTapeDiagramPainter({required this.colors});

  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Simplified side-view cattle torso + head + legs silhouette
    final bodyPaint = Paint()
      ..color = colors.indigo.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    final outlinePaint = Paint()
      ..color = colors.indigo.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final cow = Path()
      // Nose & head
      ..moveTo(w * 0.10, h * 0.36)
      ..quadraticBezierTo(w * 0.14, h * 0.22, w * 0.22, h * 0.24)
      // Neck & withers
      ..quadraticBezierTo(w * 0.29, h * 0.28, w * 0.35, h * 0.23)
      // Backline to pin bone
      ..lineTo(w * 0.80, h * 0.25)
      ..quadraticBezierTo(w * 0.85, h * 0.27, w * 0.85, h * 0.42)
      // Rear leg
      ..lineTo(w * 0.83, h * 0.86)
      ..lineTo(w * 0.77, h * 0.86)
      ..lineTo(w * 0.75, h * 0.58)
      // Belly to chest
      ..quadraticBezierTo(w * 0.56, h * 0.62, w * 0.39, h * 0.59)
      // Front leg
      ..lineTo(w * 0.37, h * 0.86)
      ..lineTo(w * 0.31, h * 0.86)
      ..lineTo(w * 0.30, h * 0.56)
      // Brisket & jaw
      ..quadraticBezierTo(w * 0.23, h * 0.52, w * 0.19, h * 0.42)
      ..lineTo(w * 0.11, h * 0.42)
      ..close();

    canvas.drawPath(cow, bodyPaint);
    canvas.drawPath(cow, outlinePaint);

    // Line A: Heart Girth vertical loop behind front leg
    final girthX = w * 0.41;
    final girthTop = h * 0.235;
    final girthBot = h * 0.595;
    final girthRect = Rect.fromCenter(
      center: Offset(girthX, (girthTop + girthBot) / 2),
      width: 22,
      height: girthBot - girthTop,
    );
    canvas.drawArc(
      girthRect,
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = colors.amber.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawArc(
      girthRect,
      math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = colors.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Line B: Body Length (Point of Shoulder -> Pin Bone)
    final shoulderPt = Offset(w * 0.31, h * 0.46);
    final pinPt = Offset(w * 0.83, h * 0.31);
    canvas.drawLine(
      shoulderPt,
      pinPt,
      Paint()
        ..color = colors.accent
        ..strokeWidth = 2.8,
    );
    for (final pt in [shoulderPt, pinPt]) {
      canvas.drawCircle(pt, 4.8, Paint()..color = colors.accent);
      canvas.drawCircle(
        pt,
        4.8,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // Labels
    void drawTag(String text, Offset pos, Color bg) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: pos,
          width: tp.width + 14,
          height: tp.height + 7,
        ),
        const Radius.circular(99),
      );
      canvas.drawRRect(r, Paint()..color = bg);
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    drawTag('A · Heart Girth', Offset(girthX, h * 0.12), colors.amber);
    drawTag(
      'B · Shoulder → Pin Length',
      Offset(w * 0.62, h * 0.47),
      colors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _CowTapeDiagramPainter oldDelegate) => false;
}
