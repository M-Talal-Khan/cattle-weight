import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'result_screen.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  int? _selectedAnimalId;

  Future<void> _pickAndPredict(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final state = context.read<AppState>();
    final result = await state.predict(
      imageBytes: bytes,
      filename: file.name,
      animalId: _selectedAnimalId,
    );
    if (!mounted) return;

    if (result != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ResultScreen(result: result)),
      );
    } else if (state.errorMessage != null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Retake Photo'),
          content: Text(state.errorMessage!),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Capture Side View')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Photo Checklist',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text('1. Take a straight side view (3–5 m away).'),
                    const Text('2. Keep the entire animal inside the frame.'),
                    const Text('3. Place the circular reference sticker facing the camera.'),
                    const SizedBox(height: 8),
                    Chip(
                      label: Text(
                        'Configured sticker: ${state.stickerDiameterCm.toStringAsFixed(1)} cm',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (state.animals.isNotEmpty)
              DropdownButtonFormField<int?>(
                initialValue: _selectedAnimalId,
                decoration: const InputDecoration(
                  labelText: 'Link to Animal (optional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Quick estimate (unlinked)'),
                  ),
                  ...state.animals.map(
                    (a) => DropdownMenuItem<int?>(
                      value: a.id,
                      child: Text(a.tag),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedAnimalId = val),
              ),
            const Spacer(),
            if (state.isLoading)
              const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Analyzing image on backend...'),
                ],
              )
            else ...[
              FilledButton.icon(
                onPressed: () => _pickAndPredict(ImageSource.camera),
                icon: const Icon(Icons.photo_camera),
                label: const Text('Take Photo'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _pickAndPredict(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Pick from Gallery'),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
