import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/cow_scan_slider.dart';
import '../widgets/hig_widgets.dart';

/// Restored KiloMoo visual system with a completely new centered-showcase layout:
/// floating glass pill navbar -> centered hero -> full-width interactive slider
/// centerpiece -> interactive 3-step switcher -> live unit converter & feature grid.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  int _activeStep = 0;
  int? _openFaqIndex = 0;
  WeightUnit _previewUnit = WeightUnit.kg;
  static const double _sampleBullKg = 412.0;

  static const _faqs = [
    (
      q: 'Does camera distance affect the weight estimate?',
      a: 'No. Because the flat 20 cm yellow sticker has a known physical size, KiloMoo calculates exact pixels-per-centimeter for each photo before measuring body length, girth, and 3D shape.',
    ),
    (
      q: 'What if the sticker sits on a curved side or gets missed?',
      a: 'KiloMoo shows a live zoomed preview before estimating weight. You can optionally place or nudge a translucent 1:1 circle yourself so it touches the sticker at minimum two opposite points.',
    ),
    (
      q: 'Can I keep using my phone while photos are processed?',
      a: 'Yes. Upload multiple photos, confirm each yellow sticker, and lock your phone or switch apps — background jobs finish on the server and sync back automatically.',
    ),
    (
      q: 'Does it work without a steel cattle scale?',
      a: 'Yes. Besides photo estimates, KiloMoo includes a built-in Schaeffer tape-measure calculator inside the Field Guide and lets you log real scale weights anytime to track true daily gain.',
    ),
  ];

  static const _steps = [
    (
      tab: '1. Sticker',
      title: 'Stick a flat 20 cm yellow circle on the animal’s flank',
      body:
          'Use a matte, rigid golden-yellow round sticker held flat against the middle of the animal’s side facing the camera. It sets real-world scale so camera distance never distorts the weight reading.',
      tip: 'Tip: Avoid glossy tape or curled edges in harsh sunlight.',
      icon: CupertinoIcons.smallcircle_circle,
    ),
    (
      tab: '2. Photo',
      title: 'Take one straight side photo 3–5 meters away',
      body:
          'Stand level with the animal’s mid-body in open shade against a clean contrasting wall. Make sure the full back, chest, belly, and legs fit inside the frame with no other cattle behind.',
      tip: 'Tip: One clean side shot beats ten rushed angled photos.',
      icon: CupertinoIcons.camera_viewfinder,
    ),
    (
      tab: '3. Confirm',
      title: 'Verify the sticker ring — results finish in the background',
      body:
          'KiloMoo detects the yellow circle in under a second so you can tap Confirm (or nudge the translucent 1:1 circle by hand for curved flanks). Heavy 3D weight estimates keep running even if you lock your phone.',
      tip: 'Tip: Upload 10+ photos at once and confirm each in a tap.',
      icon: CupertinoIcons.checkmark_seal_fill,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final isDesktop = viewportW >= 920;
    final hPad = (viewportW * 0.045).clamp(16.0, 56.0);

    return Scaffold(
      body: AuroraBackground(
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                hPad,
                isDesktop ? 88 : 80,
                hPad,
                64,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // =================================================
                        // 1. CENTERED EDITORIAL HERO
                        // =================================================
                        FadeSlideIn(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 920,
                                ),
                                child: Text(
                                  'Weigh Your Cattle From a Single Photo.',
                                  textAlign: TextAlign.center,
                                  style: HigTypography.display(
                                    color: c.label,
                                    fontSize: isDesktop ? 48 : 34,
                                    letterSpacing: isDesktop ? -1.6 : -1.0,
                                    height: 1.08,
                                  ),
                                ),
                              ),
                              SizedBox(height: isDesktop ? 12 : 12),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 580,
                                ),
                                child: Text(
                                  'Place a flat 20 cm yellow sticker on the cow’s side, snap a photo in shade, and read an estimate in kg, lb, or Maunds.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: c.secondaryLabel,
                                    fontSize: isDesktop ? 17.5 : 15.2,
                                    height: 1.54,
                                  ),
                                ),
                              ),
                              SizedBox(height: isDesktop ? 20 : 20),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 12,
                                runSpacing: 10,
                                children: [
                                  HigButton(
                                    label: 'Start Weighing Now',
                                    trailingIcon: CupertinoIcons.arrow_right,
                                    expand: false,
                                    height: isDesktop ? 46 : 46,
                                    onPressed: () =>
                                        state.openAuth(register: false),
                                  ),
                                  HigButton(
                                    label: 'Learn More',
                                    secondary: true,
                                    expand: false,
                                    height: isDesktop ? 46 : 46,
                                    onPressed: state.openPublicAbout,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: isDesktop ? 24 : 24),

                        // =================================================
                        // 2. FULL-WIDTH CENTERPIECE INTERACTIVE SLIDER
                        // =================================================
                        FadeSlideIn(
                          delayMs: 60,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isDesktop ? 700 : 960,
                              ),
                              child: Container(
                                padding: EdgeInsets.all(isDesktop ? 12 : 10),
                                decoration: BoxDecoration(
                                  color: c.card,
                                  borderRadius: BorderRadius.circular(
                                    isDesktop ? 24 : 18,
                                  ),
                                  boxShadow: c.cardShadow,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const CowScanSlider(),
                                    const SizedBox(height: 14),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      child: Wrap(
                                        alignment:
                                            WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 16,
                                        runSpacing: 8,
                                        children: [
                                          Text(
                                            'Drag the handle across the bull to compare original photo and body + sticker lock.',
                                            style: TextStyle(
                                              color: c.secondaryLabel,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _inlineMetric(
                                                c,
                                                '4,548',
                                                'photos',
                                              ),
                                              _dotSep(c),
                                              _inlineMetric(
                                                c,
                                                '98%',
                                                'lock rate',
                                              ),
                                              _dotSep(c),
                                              _inlineMetric(
                                                c,
                                                '5',
                                                'units',
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: isDesktop ? 76 : 48),

                        // =================================================
                        // 3. INTERACTIVE 3-STEP SWITCHER
                        // =================================================
                        FadeSlideIn(
                          delayMs: 80,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'How it works in three quick steps',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: isDesktop ? 30 : 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.7,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: c.surfaceWell,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (var i = 0; i < _steps.length; i++)
                                          _StepTabPill(
                                            label: _steps[i].tab,
                                            active: _activeStep == i,
                                            onTap: () => setState(
                                              () => _activeStep = i,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 880,
                                  ),
                                  child: Container(
                                    padding: EdgeInsets.all(
                                      isDesktop ? 32 : 22,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.card,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: c.cardShadow,
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeOutCubic,
                                      child: _buildStepPanel(
                                        c,
                                        _steps[_activeStep],
                                        isDesktop: isDesktop,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: isDesktop ? 76 : 48),

                        // =================================================
                        // 4. LIVE UNIT CONVERTER + 2x2 FEATURE GRID
                        // =================================================
                        FadeSlideIn(
                          delayMs: 100,
                          child: LayoutBuilder(
                            builder: (ctx, cns) {
                              final wide = cns.maxWidth >= 880;
                              final converter = _buildLiveUnitCard(c);
                              final grid = _buildFeatureGrid(
                                c,
                                state,
                                twoCol: wide,
                              );

                              if (!wide) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    converter,
                                    const SizedBox(height: 20),
                                    grid,
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 5, child: converter),
                                  const SizedBox(width: 24),
                                  Expanded(flex: 7, child: grid),
                                ],
                              );
                            },
                          ),
                        ),

                        SizedBox(height: isDesktop ? 76 : 48),

                        // =================================================
                        // 5. REAL ANNOTATED HEAVY COW SHOWCASE (TAPE + AI)
                        // =================================================
                        FadeSlideIn(
                          delayMs: 110,
                          child: _buildAnatomicalShowcase(
                            c,
                            state,
                            isDesktop: isDesktop,
                          ),
                        ),

                        SizedBox(height: isDesktop ? 76 : 48),

                        // =================================================
                        // 6. QUICK PHOTO CHECKLIST
                        // =================================================
                        FadeSlideIn(
                          delayMs: 120,
                          child: _buildPhotoTipsStrip(c, isDesktop: isDesktop),
                        ),

                        SizedBox(height: isDesktop ? 76 : 48),

                        // =================================================
                        // 7. THREE WAYS TO WEIGH COMPARISON
                        // =================================================
                        FadeSlideIn(
                          delayMs: 130,
                          child: _buildWeighingComparison(
                            c,
                            isDesktop: isDesktop,
                          ),
                        ),

                        SizedBox(height: isDesktop ? 76 : 48),

                        // =================================================
                        // 8. PRACTICAL FAQ ACCORDION
                        // =================================================
                        FadeSlideIn(
                          delayMs: 140,
                          child: _buildFaqSection(c, isDesktop: isDesktop),
                        ),

                        SizedBox(height: isDesktop ? 64 : 42),

                        // =================================================
                        // 9. COMPACT CENTERED CALL-TO-ACTION
                        // =================================================
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isDesktop ? 36 : 22,
                                vertical: isDesktop ? 32 : 24,
                              ),
                              decoration: BoxDecoration(
                                color: c.card,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: c.cardShadow,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 24,
                                runSpacing: 16,
                                children: [
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 500,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Ready to try KiloMoo?',
                                          style: TextStyle(
                                            color: c.label,
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          'Test 50 built-in cattle photos or upload directly from your phone.',
                                          style: TextStyle(
                                            color: c.secondaryLabel,
                                            fontSize: 15,
                                            height: 1.48,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      HigButton(
                                        label: 'About KiloMoo',
                                        secondary: true,
                                        expand: false,
                                        onPressed: state.openPublicAbout,
                                      ),
                                      HigButton(
                                        label: 'Start Weighing Now',
                                        trailingIcon:
                                            CupertinoIcons.arrow_right,
                                        expand: false,
                                        onPressed: () =>
                                            state.openAuth(register: false),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 38),

                        _buildFooter(context, c, state),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // FLOATING GLASS PILL NAVBAR
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 24 : 12,
                    vertical: isDesktop ? 14 : 10,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: PublicTopBar(
                        activeTab: 'overview',
                        floatingPill: true,
                        onOverview: () {},
                        onAbout: state.openPublicAbout,
                        onSignIn: () => state.openAuth(register: false),
                        onGetStarted: () => state.openAuth(register: true),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepPanel(
    HigColors c,
    ({String tab, String title, String body, String tip, IconData icon}) step, {
    required bool isDesktop,
  }) {
    final iconCircle = Container(
      width: isDesktop ? 56 : 46,
      height: isDesktop ? 56 : 46,
      decoration: BoxDecoration(
        color: c.accentSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(step.icon, size: isDesktop ? 26 : 22, color: c.accent),
    );

    final copy = Column(
      key: ValueKey(step.tab),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step.title,
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 21 : 18.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          step.body,
          style: TextStyle(
            color: c.secondaryLabel,
            fontSize: 15.2,
            height: 1.58,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: c.surfaceWell,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            step.tip,
            style: TextStyle(
              color: c.label,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    if (!isDesktop) {
      return Column(
        key: ValueKey('m-${step.tab}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [iconCircle, const SizedBox(height: 14), copy],
      );
    }

    return Row(
      key: ValueKey('d-${step.tab}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        iconCircle,
        const SizedBox(width: 22),
        Expanded(child: copy),
      ],
    );
  }

  Widget _buildLiveUnitCard(HigColors c) {
    final converted = _previewUnit.fromKg(_sampleBullKg);
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Try switching units',
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${converted.toStringAsFixed(_previewUnit.decimals)} ${_previewUnit.symbol}',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Example bull reading converted live. Change units anytime in Settings and every chart updates.',
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 14.5,
                  height: 1.52,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: WeightUnit.values.map((u) {
              final selected = u == _previewUnit;
              return GestureDetector(
                onTap: () => setState(() => _previewUnit = u),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? c.accent : c.surfaceWell,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      u.symbol,
                      style: TextStyle(
                        color: selected ? Colors.white : c.label,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid(
    HigColors c,
    AppState state, {
    required bool twoCol,
  }) {
    const features = [
      (
        icon: CupertinoIcons.layers_alt_fill,
        title: 'Batch photo queue',
        body:
            'Upload 10+ cattle photos together and let background jobs finish even if your phone locks.',
      ),
      (
        icon: CupertinoIcons.graph_circle_fill,
        title: 'Herd growth tracking',
        body:
            'Log photo estimates, tape readings, and real scale weights under one ear tag with daily gain charts.',
      ),
      (
        icon: CupertinoIcons.circle_grid_hex_fill,
        title: 'Optional hand ring fix',
        body:
            'If a sticker bends on a curved side, align the translucent 1:1 circle touching two opposite points.',
      ),
      (
        icon: CupertinoIcons.cloud_fill,
        title: 'Bring your own free GPU',
        body:
            'Attach your own private Modal server with one command and pair web or Android via link.',
      ),
    ];

    if (!twoCol) {
      return Column(
        children: [
          for (var i = 0; i < features.length; i++) ...[
            _miniFeatureTile(c, features[i]),
            if (i < features.length - 1) const SizedBox(height: 14),
          ],
        ],
      );
    }
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _miniFeatureTile(c, features[0])),
              const SizedBox(width: 16),
              Expanded(child: _miniFeatureTile(c, features[1])),
            ],
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _miniFeatureTile(c, features[2])),
              const SizedBox(width: 16),
              Expanded(child: _miniFeatureTile(c, features[3])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniFeatureTile(
    HigColors c,
    ({IconData icon, String title, String body}) f,
  ) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(f.icon, size: 22, color: c.accent),
          const SizedBox(height: 12),
          Text(
            f.title,
            style: TextStyle(
              color: c.label,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            f.body,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnatomicalShowcase(
    HigColors c,
    AppState state, {
    required bool isDesktop,
  }) {
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Image.asset(
          'assets/guide/tape_measure_real.jpg',
          fit: BoxFit.cover,
        ),
      ),
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Built on real body geometry — not guesswork',
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 29 : 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.65,
            height: 1.18,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Every photo goes through body outline detection, reference-sticker scaling, and anatomical landmark tracking (withers, shoulder, pin bone, and girth planes). The same points power our built-in Schaeffer tape-measure guide.',
          style: TextStyle(
            color: c.secondaryLabel,
            fontSize: 15.2,
            height: 1.58,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: const [
            MonoTag(text: 'A · Heart Girth'),
            MonoTag(text: 'B · Shoulder → Pin'),
            MonoTag(text: '0.992 Sticker Lock'),
          ],
        ),
        const SizedBox(height: 20),
        HigButton(
          label: 'Explore How the AI Works',
          secondary: true,
          trailingIcon: CupertinoIcons.arrow_right,
          expand: false,
          height: 44,
          onPressed: state.openResearchMonograph,
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isDesktop ? 28 : 18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: c.cardShadow,
      ),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: photo),
                const SizedBox(width: 34),
                Expanded(flex: 5, child: copy),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                photo,
                const SizedBox(height: 18),
                copy,
              ],
            ),
    );
  }

  Widget _buildPhotoTipsStrip(HigColors c, {required bool isDesktop}) {
    const tips = [
      (
        icon: CupertinoIcons.sun_min,
        title: 'Shoot in open shade',
        body: 'Avoid harsh direct sun and strong night flash shadows.',
      ),
      (
        icon: CupertinoIcons.circle_grid_3x3,
        title: 'Keep the sticker flat',
        body: 'Use a stiff, matte 20 cm yellow disc facing the camera.',
      ),
      (
        icon: CupertinoIcons.person_crop_rectangle,
        title: 'One animal in frame',
        body: 'Stand 3–5 m straight to the side against a clean wall.',
      ),
      (
        icon: CupertinoIcons.crop,
        title: 'Show hooves to back',
        body: 'Keep the full silhouette visible with no cut-off legs.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tips for the most accurate photo',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 28 : 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Four simple yard habits cut measurement error dramatically.',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.secondaryLabel, fontSize: 15),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (ctx, cns) {
            final cols = cns.maxWidth >= 860 ? 4 : (cns.maxWidth >= 520 ? 2 : 1);
            Widget card(({IconData icon, String title, String body}) t) =>
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: c.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: c.accentSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(t.icon, size: 19, color: c.accent),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        t.title,
                        style: TextStyle(
                          color: c.label,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        t.body,
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.8,
                          height: 1.48,
                        ),
                      ),
                    ],
                  ),
                );

            if (cols == 4) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < tips.length; i++) ...[
                      Expanded(child: card(tips[i])),
                      if (i < tips.length - 1) const SizedBox(width: 14),
                    ],
                  ],
                ),
              );
            }
            if (cols == 2) {
              return Column(
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: card(tips[0])),
                        const SizedBox(width: 14),
                        Expanded(child: card(tips[1])),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: card(tips[2])),
                        const SizedBox(width: 14),
                        Expanded(child: card(tips[3])),
                      ],
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < tips.length; i++) ...[
                  card(tips[i]),
                  if (i < tips.length - 1) const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeighingComparison(HigColors c, {required bool isDesktop}) {
    const rows = [
      (
        method: 'KiloMoo Photo Scale',
        gear: 'Phone + 20 cm yellow sticker',
        stress: 'Zero stress (3–5 m away)',
        speed: '~10 sec / head',
        highlight: true,
      ),
      (
        method: 'Schaeffer Chest Tape (built in)',
        gear: 'Flexible measuring tape',
        stress: 'Moderate (restraint needed)',
        speed: '1–2 min / head',
        highlight: false,
      ),
      (
        method: 'Steel Walk-On Weighbridge',
        gear: 'Heavy concrete + steel chute',
        stress: 'High (slip & injury risk)',
        speed: '3–5 min / head',
        highlight: false,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: c.cardShadow,
      ),
      padding: EdgeInsets.all(isDesktop ? 26 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Three ways to weigh your cattle',
            style: TextStyle(
              color: c.label,
              fontSize: isDesktop ? 24 : 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Log photo estimates, tape measurements, and real scale weights side-by-side inside every ear-tag profile.',
            style: TextStyle(color: c.secondaryLabel, fontSize: 14.5),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < rows.length; i++) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: rows[i].highlight ? c.accentSubtle : c.surfaceWell,
                borderRadius: BorderRadius.circular(13),
              ),
              child: isDesktop
                  ? Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            rows[i].method,
                            style: TextStyle(
                              color: rows[i].highlight ? c.accent : c.label,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            rows[i].gear,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            rows[i].stress,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            rows[i].speed,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: rows[i].highlight ? c.accent : c.label,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rows[i].method,
                          style: TextStyle(
                            color: rows[i].highlight ? c.accent : c.label,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${rows[i].gear}  ·  ${rows[i].speed}',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
            ),
            if (i < rows.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildFaqSection(HigColors c, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Common questions',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.label,
                fontSize: isDesktop ? 28 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(20),
                boxShadow: c.cardShadow,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _faqs.length; i++) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(
                        () => _openFaqIndex = _openFaqIndex == i ? null : i,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 18,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _faqs[i].q,
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 15.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  _openFaqIndex == i
                                      ? CupertinoIcons.chevron_up
                                      : CupertinoIcons.chevron_down,
                                  size: 16,
                                  color: c.secondaryLabel,
                                ),
                              ],
                            ),
                            if (_openFaqIndex == i) ...[
                              const SizedBox(height: 10),
                              Text(
                                _faqs[i].a,
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 14.5,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (i < _faqs.length - 1)
                      Divider(
                        height: 1,
                        indent: 22,
                        endIndent: 22,
                        color: c.separator,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inlineMetric(HigColors c, String val, String label) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$val ',
            style: TextStyle(
              color: c.label,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: label,
            style: TextStyle(color: c.secondaryLabel, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _dotSep(HigColors c) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Text('·', style: TextStyle(color: c.tertiaryLabel)),
  );

  Widget _buildFooter(BuildContext context, HigColors c, AppState state) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Text(
            'KiloMoo  ·  Created by Muhammad Talal Khan',
            style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
          ),
          Wrap(
            spacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: state.openPublicAbout,
                child: Text(
                  'About KiloMoo',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                ),
              ),
              TextButton(
                onPressed: state.openResearchMonograph,
                child: Text(
                  'Technical & Research Details',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                ),
              ),
              TextButton.icon(
                onPressed: () => CreditsModal.show(context),
                icon: Icon(
                  CupertinoIcons.doc_text,
                  size: 14,
                  color: c.secondaryLabel,
                ),
                label: Text(
                  'Credits & Dataset License',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepTabPill extends StatelessWidget {
  const _StepTabPill({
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
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: active ? c.cardSolid : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            boxShadow: active ? c.cardShadow : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? c.label : c.secondaryLabel,
              fontSize: 13.8,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared Top Bar for Public Overview & Public About screens.
/// Supports both floating centered glass pill (Home) and full-width bar (About).
class PublicTopBar extends StatelessWidget {
  const PublicTopBar({
    super.key,
    required this.activeTab,
    required this.onOverview,
    required this.onAbout,
    required this.onSignIn,
    required this.onGetStarted,
    this.floatingPill = false,
  });

  final String activeTab;
  final VoidCallback onOverview;
  final VoidCallback onAbout;
  final VoidCallback onSignIn;
  final VoidCallback onGetStarted;
  final bool floatingPill;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final viewportW = MediaQuery.sizeOf(context).width;
    final compact = viewportW < 680;
    final horizontalPad = (viewportW * 0.045).clamp(18.0, 56.0);

    final inner = Row(
      children: [
        GestureDetector(
          onTap: onOverview,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: AppLogo(
              size: compact ? 28 : 34,
              showWordmark: !compact || viewportW >= 360,
            ),
          ),
        ),
        const Spacer(),
        _NavTabLink(
          label: 'Home',
          active: activeTab == 'overview',
          onTap: onOverview,
        ),
        SizedBox(width: compact ? 2 : 4),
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
          const SizedBox(width: 8),
          Container(width: 1, height: 18, color: c.separator),
          const SizedBox(width: 4),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            onPressed: onSignIn,
            child: Text(
              'Sign In',
              style: TextStyle(
                color: c.label,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        SizedBox(width: compact ? 4 : 8),
        HigButton(
          label: compact ? 'Sign In' : 'Get Started',
          expand: false,
          height: compact ? 34 : 38,
          onPressed: compact ? onSignIn : onGetStarted,
        ),
      ],
    );

    if (floatingPill) {
      final pillRadius = BorderRadius.circular(compact ? 18 : 99);
      return ClipRRect(
        borderRadius: pillRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 18,
              vertical: compact ? 7 : 8,
            ),
            decoration: BoxDecoration(
              color: c.cardSolid.withValues(alpha: 0.90),
              borderRadius: pillRadius,
              border: Border.all(color: c.separator.withValues(alpha: 0.9)),
              boxShadow: c.cardShadow,
            ),
            child: inner,
          ),
        ),
      );
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: c.cardSolid.withValues(alpha: 0.90),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 14 : horizontalPad,
                    vertical: compact ? 10 : 14,
                  ),
                  child: inner,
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
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width < 680 ? 7 : 10,
          vertical: 6,
        ),
        minimumSize: Size.zero,
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: active ? c.label : c.secondaryLabel,
              fontSize: 14.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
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
