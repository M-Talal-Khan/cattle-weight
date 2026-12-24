import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/cow_scan_slider.dart';
import '../widgets/hig_widgets.dart';

/// Completely remade "Field Ledger & Optical Cobalt" Landing Screen.
/// Uses bold limestone / logo-midnight / logo-cobalt architectural bands,
/// open hairline grids (zero shadow-card soup), and a live farm-unit converter.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  WeightUnit _previewUnit = WeightUnit.kg;
  static const double _sampleBullKg = 412.0;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final isDesktop = viewportW >= 960;
    final hPad = (viewportW * 0.045).clamp(20.0, 56.0);

    return Scaffold(
      backgroundColor: c.canvas,
      body: Column(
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
              padding: EdgeInsets.zero,
              children: [
                // ===========================================================
                // 1. OPEN LIMESTONE HERO (BOLD ARCHIVO TYPE + CAMERA PLATE)
                // ===========================================================
                Container(
                  color: c.canvas,
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    isDesktop ? 54 : 26,
                    hPad,
                    isDesktop ? 62 : 34,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: isDesktop
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 55,
                                  child: _buildHeroCopy(
                                    c,
                                    state,
                                    isDesktop: true,
                                  ),
                                ),
                                const SizedBox(width: 52),
                                Expanded(
                                  flex: 45,
                                  child: _buildCameraPlate(c),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHeroCopy(c, state, isDesktop: false),
                                const SizedBox(height: 28),
                                _buildCameraPlate(c),
                              ],
                            ),
                    ),
                  ),
                ),

                // ===========================================================
                // 2. LOGO MIDNIGHT PROOF BAND (#0A1633)
                // ===========================================================
                Container(
                  color: c.brandInk,
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: isDesktop ? 34 : 26,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: LayoutBuilder(
                        builder: (ctx, cns) {
                          final wide = cns.maxWidth >= 720;
                          const metrics = [
                            (
                              value: '4,548',
                              label: 'Real cattle frames analyzed',
                              accent: Color(0xFFFFFFFF),
                            ),
                            (
                              value: '98%',
                              label: 'Automatic sticker lock rate',
                              accent: Color(0xFF38C870),
                            ),
                            (
                              value: '20 cm',
                              label: 'Standard matte yellow disc',
                              accent: Color(0xFF60A8F8),
                            ),
                            (
                              value: '5',
                              label: 'Farm & market weight units',
                              accent: Color(0xFFFFFFFF),
                            ),
                          ];

                          if (!wide) {
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: _bandStat(metrics[0])),
                                    Container(
                                      width: 1,
                                      height: 44,
                                      color: Colors.white12,
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 16,
                                        ),
                                        child: _bandStat(metrics[1]),
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Divider(
                                    height: 1,
                                    color: Colors.white12,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Expanded(child: _bandStat(metrics[2])),
                                    Container(
                                      width: 1,
                                      height: 44,
                                      color: Colors.white12,
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 16,
                                        ),
                                        child: _bandStat(metrics[3]),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          }

                          return Row(
                            children: [
                              for (var i = 0; i < metrics.length; i++) ...[
                                Expanded(child: _bandStat(metrics[i])),
                                if (i < metrics.length - 1)
                                  Container(
                                    width: 1,
                                    height: 50,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    color: Colors.white12,
                                  ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // ===========================================================
                // 3. OPEN 3-STEP FIELD PROCESS (ZERO BOXED CARDS)
                // ===========================================================
                Container(
                  color: c.canvas,
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    isDesktop ? 76 : 48,
                    hPad,
                    isDesktop ? 64 : 40,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 660),
                            child: Text(
                              'Three steps in the yard. Zero walk-on scales.',
                              style: HigTypography.heading(
                                color: c.label,
                                fontSize: isDesktop ? 34 : 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 580),
                            child: Text(
                              'A flat 20 cm yellow sticker gives real-world scale, so camera distance does not skew the reading.',
                              style: TextStyle(
                                color: c.secondaryLabel,
                                fontSize: 15.8,
                                height: 1.55,
                              ),
                            ),
                          ),
                          SizedBox(height: isDesktop ? 36 : 26),
                          Divider(height: 1, color: c.separator),
                          LayoutBuilder(
                            builder: (ctx, cns) {
                              final wide = cns.maxWidth >= 780;
                              const steps = [
                                (
                                  num: 'Step 1',
                                  title: 'Stick a matte yellow disc',
                                  body:
                                      'Place a flat, non-glossy 20 cm circle against the animal’s mid-side facing the lens.',
                                ),
                                (
                                  num: 'Step 2',
                                  title: 'Shoot straight from the side',
                                  body:
                                      'Stand 3–5 meters back in open shade against a clean wall with no extra cattle behind.',
                                ),
                                (
                                  num: 'Step 3',
                                  title: 'Check the ring and read weight',
                                  body:
                                      'Confirm the sticker circle in one tap (or nudge it by hand), then read the weight as background jobs finish.',
                                ),
                              ];

                              if (!wide) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < steps.length; i++) ...[
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 22,
                                        ),
                                        child: _stepColumn(c, steps[i]),
                                      ),
                                      if (i < steps.length - 1)
                                        Divider(height: 1, color: c.separator),
                                    ],
                                  ],
                                );
                              }

                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < steps.length; i++) ...[
                                      Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            i == 0 ? 0 : 28,
                                            28,
                                            i == 2 ? 0 : 28,
                                            24,
                                          ),
                                          child: _stepColumn(c, steps[i]),
                                        ),
                                      ),
                                      if (i < steps.length - 1)
                                        Container(
                                          width: 1,
                                          color: c.separator,
                                        ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                          Divider(height: 1, color: c.separator),
                        ],
                      ),
                    ),
                  ),
                ),

                // ===========================================================
                // 4. INTERACTIVE LIVE UNIT CONVERTER + FIELD CAPABILITIES
                // ===========================================================
                Container(
                  color: c.card,
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: isDesktop ? 72 : 44,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: LayoutBuilder(
                        builder: (ctx, cns) {
                          final wide = cns.maxWidth >= 860;
                          final converter = _buildLiveUnitShowcase(c);
                          final capabilities = _buildCapabilityLedger(c);

                          if (!wide) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                converter,
                                const SizedBox(height: 36),
                                capabilities,
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: converter),
                              const SizedBox(width: 56),
                              Expanded(flex: 7, child: capabilities),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // ===========================================================
                // 5. THREE WEIGHING METHODS LEDGER TABLE
                // ===========================================================
                Container(
                  color: c.canvas,
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: isDesktop ? 72 : 44,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Compare how cattle are weighed',
                            style: HigTypography.heading(
                              color: c.label,
                              fontSize: isDesktop ? 32 : 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Use photo estimates for speed, built-in Schaeffer tape math for quick physical checks, and scale weights when available.',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 15.4,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildComparisonLedger(c),
                        ],
                      ),
                    ),
                  ),
                ),

                // ===========================================================
                // 6. FULL-WIDTH COBALT ACTION BAND (#2B56C6)
                // ===========================================================
                Container(
                  color: c.accent,
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: isDesktop ? 56 : 40,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 28,
                        runSpacing: 22,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ready to weigh your herd?',
                                  style: HigTypography.heading(
                                    color: Colors.white,
                                    fontSize: isDesktop ? 36 : 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Test 50 built-in cattle photos right away or upload straight from your phone.',
                                  style: TextStyle(
                                    color: Color(0xFFE6ECFF),
                                    fontSize: 16,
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
                              _InverseActionButton(
                                label: 'Start Weighing Now',
                                bg: Colors.white,
                                fg: const Color(0xFF0A1633),
                                trailing: CupertinoIcons.arrow_right,
                                onTap: () => state.openAuth(register: false),
                              ),
                              _InverseActionButton(
                                label: 'About KiloMoo',
                                bg: Colors.transparent,
                                fg: Colors.white,
                                borderColor: Colors.white54,
                                onTap: state.openPublicAbout,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ===========================================================
                // 7. DEEP MIDNIGHT FOOTER (#0A1633)
                // ===========================================================
                Container(
                  color: c.brandInk,
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: 28,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 20,
                        runSpacing: 12,
                        children: [
                          const Text(
                            'KiloMoo  ·  Built by Muhammad Talal Khan',
                            style: TextStyle(
                              color: Color(0xFFB4C3DC),
                              fontSize: 13.8,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Wrap(
                            spacing: 14,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _footerLink('About KiloMoo', state.openPublicAbout),
                              _footerLink(
                                'Technical & Research Details',
                                state.openResearchMonograph,
                              ),
                              _footerLink(
                                'Credits & License',
                                () => CreditsModal.show(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCopy(
    HigColors c,
    AppState state, {
    required bool isDesktop,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Know what your cattle weigh from one photo.',
          style: HigTypography.display(
            color: c.label,
            fontSize: isDesktop ? 56 : 36,
            letterSpacing: isDesktop ? -1.5 : -0.9,
            height: 1.04,
          ),
        ),
        SizedBox(height: isDesktop ? 20 : 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            'Place a flat 20 cm yellow sticker on the flank, shoot in shade, and read weight in kg, lb, or Maunds.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: isDesktop ? 17.5 : 15.6,
              height: 1.56,
            ),
          ),
        ),
        SizedBox(height: isDesktop ? 30 : 22),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            HigButton(
              label: 'Start Weighing Now',
              trailingIcon: CupertinoIcons.arrow_right,
              expand: false,
              height: isDesktop ? 50 : 48,
              onPressed: () => state.openAuth(register: false),
            ),
            HigButton(
              label: 'Learn More',
              secondary: true,
              expand: false,
              height: isDesktop ? 50 : 48,
              onPressed: state.openPublicAbout,
            ),
          ],
        ),
        SizedBox(height: isDesktop ? 28 : 20),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.checkmark_shield_fill,
              size: 16,
              color: c.emerald,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                'Web + Android  ·  50 built-in sample photos',
                style: TextStyle(
                  color: c.tertiaryLabel,
                  fontSize: 13.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCameraPlate(HigColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.separator, width: 1.0),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CowScanSlider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: c.emerald,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Drag across the bull to inspect outline & yellow sticker lock',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 12.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bandStat(({String value, String label, Color accent}) item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.value,
          style: HigTypography.display(
            color: item.accent,
            fontSize: 32,
            letterSpacing: -0.9,
            height: 1.05,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        const SizedBox(height: 5),
        Text(
          item.label,
          style: const TextStyle(
            color: Color(0xFFB4C3DC),
            fontSize: 13.4,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _stepColumn(
    HigColors c,
    ({String num, String title, String body}) step,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step.num,
          style: HigTypography.mono(
            color: c.accent,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          step.title,
          style: HigTypography.heading(
            color: c.label,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          step.body,
          style: TextStyle(
            color: c.secondaryLabel,
            fontSize: 15,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  Widget _buildLiveUnitShowcase(HigColors c) {
    final converted = _previewUnit.fromKg(_sampleBullKg);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.canvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.separator, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sample bull readout',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${converted.toStringAsFixed(_previewUnit.decimals)} ${_previewUnit.symbol}',
              style: HigTypography.display(
                color: c.label,
                fontSize: 48,
                letterSpacing: -1.4,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Switch units anytime in Settings — every estimate, chart, and CSV export updates automatically.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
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
                    duration: HigMotion.quick,
                    curve: HigMotion.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? c.accent : c.card,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: selected ? c.accent : c.separator,
                        width: 1.0,
                      ),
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

  Widget _buildCapabilityLedger(HigColors c) {
    const items = [
      (
        icon: CupertinoIcons.layers_alt,
        title: 'Batch photo queue that survives phone lock',
        detail:
            'Upload 10+ photos at once, confirm stickers rapidly, and let background jobs finish on the server even if you switch apps.',
      ),
      (
        icon: CupertinoIcons.graph_square,
        title: 'Herd profiles, daily gain & CSV reports',
        detail:
            'Log photo weights, chest-tape checks, and real scale weights under one ear tag to follow average daily gain toward market targets.',
      ),
      (
        icon: CupertinoIcons.viewfinder,
        title: 'Optional hand sticker circle adjustment',
        detail:
            'If a sticker sits on a curved flank, place the translucent 1:1 circle yourself touching at least two opposite edges.',
      ),
      (
        icon: CupertinoIcons.cloud_upload,
        title: 'Bring your own free GPU server',
        detail:
            'Run your own private Modal backend in one command using free monthly credits and pair the web or Android app via a link.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          Padding(
            padding: EdgeInsets.symmetric(vertical: i == 0 ? 4 : 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(items[i].icon, size: 20, color: c.accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].title,
                        style: HigTypography.heading(
                          color: c.label,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items[i].detail,
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 14.5,
                          height: 1.52,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (i < items.length - 1) Divider(height: 1, color: c.separator),
        ],
      ],
    );
  }

  Widget _buildComparisonLedger(HigColors c) {
    final rows = [
      (
        method: 'KiloMoo Photo Scale',
        equipment: 'Phone + 20 cm yellow sticker',
        stress: 'None (stand 3–5 m away)',
        time: '~10 sec / head',
        highlight: true,
      ),
      (
        method: 'Schaeffer Chest Tape (built in)',
        equipment: 'Cloth measuring tape',
        stress: 'Moderate (restraint needed)',
        time: '1–2 min / head',
        highlight: false,
      ),
      (
        method: 'Steel Walk-On Weighbridge',
        equipment: 'Heavy concrete + steel scale',
        stress: 'High (chute & ramp)',
        time: '3–5 min / head',
        highlight: false,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.separator, width: 1.0),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              color: rows[i].highlight ? c.accentSubtle : Colors.transparent,
              child: LayoutBuilder(
                builder: (ctx, cns) {
                  final compact = cns.maxWidth < 680;
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rows[i].method,
                          style: TextStyle(
                            color: rows[i].highlight ? c.accent : c.label,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${rows[i].equipment}  ·  ${rows[i].time}',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          'Animal stress: ${rows[i].stress}',
                          style: TextStyle(
                            color: c.tertiaryLabel,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    );
                  }
                  return Row(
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
                          rows[i].equipment,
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
                          rows[i].time,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: rows[i].highlight ? c.emerald : c.label,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (i < rows.length - 1) Divider(height: 1, color: c.separator),
          ],
        ],
      ),
    );
  }

  Widget _footerLink(String label, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFD5E0F2),
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _InverseActionButton extends StatelessWidget {
  const _InverseActionButton({
    required this.label,
    required this.bg,
    required this.fg,
    this.borderColor,
    this.trailing,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color? borderColor;
  final IconData? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1.2)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Icon(trailing, size: 16, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared Top Bar for Public Home & Public About screens.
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
    final hPad = (viewportW * 0.045).clamp(16.0, 56.0);

    return Container(
      decoration: BoxDecoration(
        color: c.cardSolid,
        border: Border(bottom: BorderSide(color: c.separator, width: 1.0)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 14 : hPad,
                vertical: compact ? 10 : 12,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: onOverview,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: AppLogo(
                        size: compact ? 32 : 36,
                        showWordmark: !compact || viewportW >= 355,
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
                    const SizedBox(width: 12),
                    Container(width: 1, height: 20, color: c.separator),
                    const SizedBox(width: 10),
                    TextButton(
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
                  SizedBox(width: compact ? 6 : 10),
                  HigButton(
                    label: compact ? 'Sign In' : 'Get Started',
                    expand: false,
                    height: compact ? 36 : 40,
                    onPressed: compact ? onSignIn : onGetStarted,
                  ),
                ],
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
              color: active ? c.accent : c.secondaryLabel,
              fontSize: 14.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: HigMotion.quick,
            curve: HigMotion.easeOut,
            width: active ? 20 : 0,
            height: 2,
            color: c.accent,
          ),
        ],
      ),
    );
  }
}
