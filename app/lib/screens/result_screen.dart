import 'dart:convert';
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
  });

  final PredictionResult result;
  final Uint8List? originalBytes;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _showOverlay = true;
  final _actualKgCtrl = TextEditingController();
  double? _savedActualKg;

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

    return Scaffold(
      appBar: AppBar(title: const Text('Weight Estimate')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 44),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero Weight Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: c.separator, width: 0.8),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.accent.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'ESTIMATED BODY WEIGHT • ${r.modelVersion.toUpperCase()}',
                            style: TextStyle(
                              color: c.accent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: r.weightKg.toStringAsFixed(1),
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 52,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.5,
                                ),
                              ),
                              TextSpan(
                                text: ' kg',
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_savedActualKg != null && diffKg != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Scale Ground Truth: ${_savedActualKg!.toStringAsFixed(1)} kg  •  Abs Error: ${diffKg.toStringAsFixed(1)} kg',
                            style: TextStyle(
                              color: c.indigo,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // AI Overlay vs Original Photo Card
                  if (activeBytes != null) ...[
                    if (widget.originalBytes != null && overlayBytes != null) ...[
                      CupertinoSlidingSegmentedControl<bool>(
                        groupValue: _showOverlay,
                        thumbColor: c.card,
                        backgroundColor: c.tertiaryFill,
                        children: const {
                          true: Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'AI Skeleton & Mask Overlay',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          false: Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Original Photo',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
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
                      padding: const EdgeInsets.all(12),
                      footer:
                          'Blue contour = YOLOv8-seg silhouette • Green ring = verified reference sticker • Magenta lines = 9-keypoint anatomical pose.',
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 420),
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
                      header: 'Optional Weighing-Scale Ground Truth',
                      padding: const EdgeInsets.all(16),
                      footer:
                          'If you also weighed this animal on a physical scale, save it here for accuracy tracking and sticker calibration.',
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
                                  hintText: 'e.g. 172.5',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            HigButton(
                              label: 'Save',
                              expand: false,
                              onPressed: _saveActualWeight,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                  ],

                  // Anatomical Dimensions & Sticker Scale
                  HigSection(
                    header: 'Normalized Anatomical Indices & Scale',
                    children: [
                      HigRow(
                        icon: CupertinoIcons.scope,
                        iconTint: c.amber,
                        title: 'Verified Sticker Radius',
                        trailing: Text(
                          '${r.sticker.radiusPx.toStringAsFixed(1)} px (${r.sticker.scaleFactor.toStringAsFixed(2)}×)',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      HigRow(
                        icon: CupertinoIcons.resize_v,
                        iconTint: c.accent,
                        title: 'Chest Depth / Heart Girth Index',
                        trailing: Text(
                          '${r.measurementsCm.heartGirth.toStringAsFixed(1)} cm',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      HigRow(
                        icon: CupertinoIcons.resize_h,
                        iconTint: c.indigo,
                        title: 'Body Length Index',
                        trailing: Text(
                          '${r.measurementsCm.bodyLength.toStringAsFixed(1)} cm',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      HigRow(
                        icon: CupertinoIcons.arrow_up_down,
                        iconTint: c.accent,
                        title: 'Withers / Hip Height Index',
                        trailing: Text(
                          '${r.measurementsCm.withersHeight.toStringAsFixed(1)} / ${r.measurementsCm.hipHeight.toStringAsFixed(1)} cm',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Pipeline Latency Breakdown (great for live demo)
                  HigSection(
                    header:
                        'Pipeline Stage Latency (${r.totalLatencyMs} ms total)',
                    children: [
                      for (final entry in r.timingMs.entries)
                        HigRow(
                          icon: CupertinoIcons.timer,
                          iconTint: c.indigo,
                          title: _stageLabel(entry.key),
                          trailing: Text(
                            '${entry.value} ms',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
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
