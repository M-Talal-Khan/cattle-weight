import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import '../widgets/weight_dialogs.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.result,
    this.originalBytes,
    this.initialActualKg,
  });

  final PredictionResult result;
  final Uint8List? originalBytes;
  final double? initialActualKg;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _showOverlay = true;
  late final TextEditingController _actualCtrl;
  double? _savedActualKg;
  String? _weightError;
  bool _justSaved = false;

  @override
  void initState() {
    super.initState();
    _savedActualKg = widget.initialActualKg;
    final unit = context.read<AppState>().weightUnit;
    _actualCtrl = TextEditingController(
      text: widget.initialActualKg != null
          ? unit.fromKg(widget.initialActualKg!).toStringAsFixed(unit.decimals)
          : '',
    );
  }

  @override
  void dispose() {
    _actualCtrl.dispose();
    super.dispose();
  }

  Uint8List? _decodeOverlay() {
    if (widget.result.overlayPngBase64.isEmpty) return null;
    try {
      return base64Decode(widget.result.overlayPngBase64);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveActualWeight() async {
    final id = widget.result.measurementId;
    if (id == null) {
      setState(
        () => _weightError =
            'This preview has no saved database ID yet.',
      );
      return;
    }
    final state = context.read<AppState>();
    final parsed = parseCattleWeightInput(_actualCtrl.text, state.weightUnit);
    if (!parsed.isValid || parsed.weightKg == null) {
      setState(() => _weightError = parsed.error);
      return;
    }

    setState(() => _weightError = null);
    final updated = await state.saveActualWeight(
      measurementId: id,
      actualKg: parsed.weightKg!,
    );
    if (!mounted) return;
    if (updated != null) {
      if (!kIsWeb) HapticFeedback.mediumImpact();
      setState(() {
        _savedActualKg = updated.actualKg;
        _justSaved = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Real weight saved — growth & accuracy updated.'),
        ),
      );
    } else {
      setState(
        () => _weightError =
            state.errorMessage ?? 'Could not save real weight. Try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final unit = state.weightUnit;
    final r = widget.result;
    final convertedWeight = unit.fromKg(r.weightKg);

    final overlayBytes = _decodeOverlay();
    final activeBytes = _showOverlay
        ? (overlayBytes ?? widget.originalBytes)
        : (widget.originalBytes ?? overlayBytes);

    final diffKg = _savedActualKg != null
        ? (r.weightKg - _savedActualKg!).abs()
        : null;
    final maxStageMs = r.timingMs.values.isEmpty
        ? 1
        : math.max(1, r.timingMs.values.reduce(math.max));

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 16.0 : 26.0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Weight Result')),
      body: AuroraBackground(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, 56),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Weight Display in Preferred Unit!
                      FadeSlideIn(
                        child: HigSection(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 20 : 30,
                            vertical: isMobile ? 26 : 34,
                          ),
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Estimated Cattle Weight',
                                  style: TextStyle(
                                    color: c.accent,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: convertedWeight),
                                    duration: const Duration(milliseconds: 300),
                                    curve: HigMotion.easeOut,
                                    builder: (_, val, _) => RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: val.toStringAsFixed(
                                              unit.decimals,
                                            ),
                                            style: TextStyle(
                                              color: c.label,
                                              fontSize: isMobile ? 48 : 60,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -2.0,
                                            ),
                                          ),
                                          TextSpan(
                                            text: ' ${unit.symbol}',
                                            style: TextStyle(
                                              color: c.secondaryLabel,
                                              fontSize: isMobile ? 20 : 24,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (unit != WeightUnit.kg) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '(${r.weightKg.toStringAsFixed(1)} kg)',
                                    style: TextStyle(
                                      color: c.secondaryLabel,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (_savedActualKg != null &&
                                    diffKg != null) ...[
                                  const SizedBox(height: 12),
                                  MonoTag(
                                    text:
                                        'Scale Weight: ${unit.formatKg(_savedActualKg!)}  •  Difference: ±${unit.formatKg(diffKg)}',
                                    tint: c.accent,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Summary Strip (3-col on wide, 2+1 on mobile so card headers never clip!)
                      FadeSlideIn(
                        delayMs: 60,
                        child: LayoutBuilder(
                          builder: (ctx, cns) {
                            final wide = cns.maxWidth >= 560;
                            final card1 = HigStatCard(
                              icon: CupertinoIcons.scope,
                              tint: c.amber,
                              label: 'Sticker Diameter',
                              value: (r.sticker.radiusPx * 2).toStringAsFixed(0),
                              unit: 'px',
                              caption: 'Locked on flank',
                            );
                            final card2 = HigStatCard(
                              icon: CupertinoIcons.timer,
                              tint: c.indigo,
                              label: 'Processing Time',
                              value: (r.totalLatencyMs / 1000.0)
                                  .toStringAsFixed(1),
                              unit: 's',
                              caption: 'Total calculation',
                            );
                            final card3 = HigStatCard(
                              icon: CupertinoIcons.gauge,
                              tint: c.accent,
                              label: 'Display Unit',
                              value: unit.symbol,
                              caption: unit.fullName,
                            );
                            if (wide) {
                              return Row(
                                children: [
                                  Expanded(child: card1),
                                  const SizedBox(width: 16),
                                  Expanded(child: card2),
                                  const SizedBox(width: 16),
                                  Expanded(child: card3),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: card1),
                                    const SizedBox(width: 12),
                                    Expanded(child: card2),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(width: double.infinity, child: card3),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Immediate Above-the-Photo Real Weight Input (HCI Visibility & Feedback)
                      if (r.measurementId != null) ...[
                        HigSection(
                          header: _savedActualKg != null
                              ? 'Real Weight Logged (${unit.formatKg(_savedActualKg!)})'
                              : 'Have the Real Weight? Log It Here (Optional)',
                          padding: const EdgeInsets.all(20),
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'If you also weighed or measured this animal yourself, enter it below to update its herd growth record and compare AI accuracy.',
                                  style: TextStyle(
                                    color: c.secondaryLabel,
                                    fontSize: 13.5,
                                    height: 1.44,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ValidatedWeightField(
                                        controller: _actualCtrl,
                                        unit: unit,
                                        hintKg: r.weightKg,
                                        labelText:
                                            'Real Physical Weight (${unit.symbol})',
                                        errorText: _weightError,
                                        onChanged: (_) {
                                          if (_weightError != null ||
                                              _justSaved) {
                                            setState(() {
                                              _weightError = null;
                                              _justSaved = false;
                                            });
                                          }
                                        },
                                        onSubmitted: _saveActualWeight,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    HigButton(
                                      label: _justSaved
                                          ? '✓ Saved'
                                          : 'Save Weight',
                                      expand: false,
                                      height: 52,
                                      onPressed: state.isLoading
                                          ? null
                                          : _saveActualWeight,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                      ],

                      // Overlay vs Original Photo Toggle
                      if (activeBytes != null) ...[
                        if (widget.originalBytes != null &&
                            overlayBytes != null) ...[
                          SizedBox(
                            width: double.infinity,
                            child: CupertinoSlidingSegmentedControl<bool>(
                              groupValue: _showOverlay,
                              thumbColor: c.accent,
                              backgroundColor: c.surfaceWell,
                              children: {
                                true: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 8,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'AI Overlay',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: _showOverlay
                                            ? Colors.white
                                            : c.label,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                false: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 8,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Original Photo',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: !_showOverlay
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
                                if (v != null) {
                                  if (!kIsWeb) HapticFeedback.selectionClick();
                                  setState(() => _showOverlay = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        HigSection(
                          padding: const EdgeInsets.all(16),
                          footer:
                              'Pinch or scroll on the photo to zoom in • Blue outline shows body shape • Circle marks reference sticker • Connected dots show landmarks.',
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 460,
                                ),
                                child: InteractiveViewer(
                                  minScale: 1.0,
                                  maxScale: 6.0,
                                  child: Image.memory(
                                    activeBytes,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Step Timing Breakdown
                      HigSection(
                        header: 'Step-by-Step Timing',
                        padding: const EdgeInsets.all(20),
                        children: [
                          Column(
                            children: [
                              for (final entry in r.timingMs.entries)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: _LatencyBarRow(
                                    label: _stageLabel(entry.key),
                                    ms: entry.value,
                                    fraction: entry.value / maxStageMs,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _stageLabel(String key) {
    return switch (key) {
      'segmentation' => 'Body Outline Detection',
      'sticker' => 'Round Sticker Scale Check',
      'pose' => 'Body Measurement Points',
      'depth' => '3D Shape Estimation',
      'features' => 'Body Proportions',
      'regression' => 'Final Weight Calculation',
      _ => key,
    };
  }
}

class _LatencyBarRow extends StatelessWidget {
  const _LatencyBarRow({
    required this.label,
    required this.ms,
    required this.fraction,
  });

  final String label;
  final int ms;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: c.label,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$ms ms',
              style: TextStyle(
                color: c.accent,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 7,
            color: c.surfaceWell,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction.clamp(0.03, 1.0)),
              duration: const Duration(milliseconds: 280),
              curve: HigMotion.easeOut,
              builder: (_, val, _) => FractionallySizedBox(
                widthFactor: val,
                child: Container(color: c.accent),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
