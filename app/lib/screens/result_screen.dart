import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';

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
  late final TextEditingController _actualKgCtrl;
  double? _savedActualKg;

  @override
  void initState() {
    super.initState();
    _savedActualKg = widget.initialActualKg;
    _actualKgCtrl = TextEditingController(
      text: widget.initialActualKg?.toStringAsFixed(1) ?? '',
    );
  }

  @override
  void dispose() {
    _actualKgCtrl.dispose();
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
    final val = double.tryParse(_actualKgCtrl.text.trim());
    if (id == null || val == null || val <= 0) return;

    final updated = await context.read<AppState>().saveActualWeight(
      measurementId: id,
      actualKg: val,
    );
    if (updated != null && mounted) {
      setState(() => _savedActualKg = updated.actualKg);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Actual scale weight recorded.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final r = widget.result;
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

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('AI Weight Analysis')),
      body: AuroraBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 48),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 940),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Glass Weight Card with Animated Count-Up
                      FadeSlideIn(
                        child: HigSection(
                          glowColor: c.accent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 32,
                          ),
                          children: [
                            Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: c.buttonGradient,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'ESTIMATED LIVE WEIGHT • ${r.modelVersion.toUpperCase()}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: r.weightKg),
                                  duration: const Duration(milliseconds: 950),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, val, _) => ShaderMask(
                                    shaderCallback: (bounds) => LinearGradient(
                                      colors: [
                                        c.label,
                                        c.isDark ? c.cyan : c.accent,
                                      ],
                                    ).createShader(bounds),
                                    child: RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: val.toStringAsFixed(1),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 60,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -2.0,
                                            ),
                                          ),
                                          const TextSpan(
                                            text: ' kg',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 24,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (_savedActualKg != null && diffKg != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.cyan.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: c.cyan.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      'Scale Ground Truth: ${_savedActualKg!.toStringAsFixed(1)} kg  •  Delta: ±${diffKg.toStringAsFixed(1)} kg',
                                      style: TextStyle(
                                        color: c.cyan,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Summary Cards Strip
                      FadeSlideIn(
                        delayMs: 60,
                        child: Row(
                          children: [
                            Expanded(
                              child: HigStatCard(
                                icon: CupertinoIcons.scope,
                                tint: c.amber,
                                label: 'Sticker Radius',
                                value: r.sticker.radiusPx.toStringAsFixed(1),
                                unit: 'px',
                                caption:
                                    'Scale ${r.sticker.scaleFactor.toStringAsFixed(2)}×',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: HigStatCard(
                                icon: CupertinoIcons.timer,
                                tint: c.indigo,
                                label: 'Total Inference',
                                value: '${r.totalLatencyMs}',
                                unit: 'ms',
                                caption: '6-stage CV pipeline',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: HigStatCard(
                                icon: CupertinoIcons.cube_box_fill,
                                tint: c.cyan,
                                label: 'Model Bundle',
                                value: r.modelVersion,
                                caption: 'NMI + LASSO',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // AI Overlay vs Original Viewer
                      if (activeBytes != null) ...[
                        if (widget.originalBytes != null &&
                            overlayBytes != null) ...[
                          CupertinoSlidingSegmentedControl<bool>(
                            groupValue: _showOverlay,
                            thumbColor: c.accent,
                            backgroundColor: c.tertiaryFill,
                            children: {
                              true: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                child: Text(
                                  'AI Skeleton & Silhouette Overlay',
                                  style: TextStyle(
                                    color: _showOverlay
                                        ? Colors.white
                                        : c.label,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              false: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                child: Text(
                                  'Original Photograph',
                                  style: TextStyle(
                                    color: !_showOverlay
                                        ? Colors.white
                                        : c.label,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            },
                            onValueChanged: (v) {
                              if (v != null) setState(() => _showOverlay = v);
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                        HigSection(
                          padding: const EdgeInsets.all(14),
                          footer:
                              'Blue silhouette = YOLOv8-seg mask • Ring = verified reference disc • Magenta skeleton = 9 anatomical landmarks.',
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 440,
                                ),
                                child: Image.memory(
                                  activeBytes,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                      ],

                      // Ground-Truth Scale Weight Logger
                      if (r.measurementId != null) ...[
                        HigSection(
                          header: 'Record Physical Scale Weight (Optional)',
                          padding: const EdgeInsets.all(18),
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _actualKgCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: const InputDecoration(
                                      labelText: 'Actual Scale Weight (kg)',
                                      hintText: 'e.g. 169.0',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                HigButton(
                                  label: 'Save Scale kg',
                                  expand: false,
                                  onPressed: _saveActualWeight,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                      ],

                      // Animated Stage Latency Breakdown
                      HigSection(
                        header:
                            'Pipeline Execution Telemetry (${r.totalLatencyMs} ms)',
                        padding: const EdgeInsets.all(18),
                        children: [
                          Column(
                            children: [
                              for (final entry in r.timingMs.entries)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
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
      'segmentation' => 'YOLOv8-seg Cow Silhouette',
      'sticker' => 'Classical DIP Sticker Scale',
      'pose' => 'YOLOv8-pose 9 Keypoints',
      'depth' => 'Apple Depth Pro 3D Point Cloud',
      'features' => '102 Shape & Pose Descriptors',
      'regression' => 'NMI + LASSO Weight Regression',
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
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$ms ms',
              style: TextStyle(
                color: c.cyan,
                fontSize: 13,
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
            color: c.tertiaryFill,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction.clamp(0.03, 1.0)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, val, _) => FractionallySizedBox(
                widthFactor: val,
                child: Container(
                  decoration: BoxDecoration(gradient: c.primaryGradient),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
