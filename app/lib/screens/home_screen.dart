import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import 'result_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onStartCapture});

  final VoidCallback onStartCapture;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('CattleWeight'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh animals',
            onPressed: state.refreshAnimals,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshAnimals,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Single Side-View Weight Estimator',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sticker: ${state.stickerDiameterCm.toStringAsFixed(1)} cm  •  Server: ${state.serverUrl}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: onStartCapture,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Measure Cattle Weight'),
                    ),
                  ],
                ),
              ),
            ),
            if (state.lastResult != null) ...[
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.monitor_weight_outlined),
                  title: Text(
                    'Last Estimate: ${state.lastResult!.weightKg.toStringAsFixed(1)} kg',
                  ),
                  subtitle: Text('Model: ${state.lastResult!.modelVersion}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ResultScreen(result: state.lastResult!),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Registered Animals',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton.icon(
                  onPressed: () => _showAddAnimalDialog(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Animal'),
                ),
              ],
            ),
            if (state.animals.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No animals registered yet.\nTap "Add Animal" or measure directly.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...state.animals.map(
                (animal) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.pets)),
                    title: Text(animal.tag),
                    subtitle: Text(animal.breed ?? 'Breed not set'),
                    trailing: const Icon(Icons.history),
                    onTap: () => _showAnimalHistory(context, animal),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddAnimalDialog(BuildContext context) async {
    final tagCtrl = TextEditingController();
    final breedCtrl = TextEditingController();
    final state = context.read<AppState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Animal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: tagCtrl,
              decoration: const InputDecoration(labelText: 'Animal Tag (e.g. COW-001)'),
            ),
            TextField(
              controller: breedCtrl,
              decoration: const InputDecoration(labelText: 'Breed (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final tag = tagCtrl.text.trim();
              if (tag.isEmpty) return;
              Navigator.of(ctx).pop();
              await state.createAnimal(
                tag: tag,
                breed: breedCtrl.text.trim(),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAnimalHistory(BuildContext context, Animal animal) async {
    final detail = await context.read<AppState>().fetchAnimalDetail(animal.id);
    if (!context.mounted) return;
    final measurements = detail?.measurements ?? [];

    await showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${animal.tag} — History (${measurements.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (measurements.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No measurements recorded for this animal yet.'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: measurements.length,
                  itemBuilder: (_, idx) {
                    final m = measurements[idx];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.scale),
                      title: Text('${m.predictedKg.toStringAsFixed(1)} kg'),
                      subtitle: Text(
                        '${m.modelVersion} • Sticker ${m.stickerCm} cm • ${m.createdAt.toLocal()}',
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
