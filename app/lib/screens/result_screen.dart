import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/prediction.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result});

  final PredictionResult result;

  Uint8List? _decodeOverlay() {
    if (result.overlayPngBase64.isEmpty) return null;
    try {
      return base64Decode(result.overlayPngBase64);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final overlayBytes = _decodeOverlay();
    final m = result.measurementsCm;

    return Scaffold(
      appBar: AppBar(title: const Text('Weight Estimate')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Estimated Live Weight',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${result.weightKg.toStringAsFixed(1)} kg',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text('Model: ${result.modelVersion}'),
                ],
              ),
            ),
          ),
          if (overlayBytes != null) ...[
            const SizedBox(height: 16),
            Text(
              'Segmentation & Keypoint Overlay',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(overlayBytes, fit: BoxFit.contain),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Body Measurements',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                _metricRow('Heart Girth', '${m.heartGirth.toStringAsFixed(1)} cm'),
                const Divider(height: 1),
                _metricRow('Body Length', '${m.bodyLength.toStringAsFixed(1)} cm'),
                const Divider(height: 1),
                _metricRow('Withers Height', '${m.withersHeight.toStringAsFixed(1)} cm'),
                const Divider(height: 1),
                _metricRow('Hip Height', '${m.hipHeight.toStringAsFixed(1)} cm'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.adjust),
              title: Text(
                'Sticker radius: ${result.sticker.radiusPx.toStringAsFixed(1)} px',
              ),
              subtitle: Text(
                'Scale factor: ${result.sticker.scaleFactor.toStringAsFixed(2)}',
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Measure Another Animal'),
          ),
        ],
      ),
    );
  }

  Widget _metricRow(String label, String value) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
