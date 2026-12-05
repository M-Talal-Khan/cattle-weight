import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';

class AnimalDetailScreen extends StatefulWidget {
  const AnimalDetailScreen({
    super.key,
    required this.animalId,
    required this.initialTag,
    required this.onWeighAnimal,
  });

  final int animalId;
  final String initialTag;
  final VoidCallback onWeighAnimal;

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  Animal? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final fetched = await context.read<AppState>().fetchAnimalDetail(
      widget.animalId,
    );
    if (mounted) {
      setState(() {
        _detail = fetched;
        _loading = false;
      });
    }
  }

  Future<void> _promptActualWeight(MeasurementRecord rec) async {
    final ctrl = TextEditingController(
      text: rec.actualKg?.toStringAsFixed(1) ?? '',
    );
    final state = context.read<AppState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Scale Weight'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Actual Weighing-Scale Weight (kg)',
            hintText: 'e.g. 185.0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final val = double.tryParse(ctrl.text.trim());
      if (val != null && val > 0) {
        await state.saveActualWeight(measurementId: rec.id, actualKg: val);
        await _load();
      }
    }
  }

  String _fmtDate(DateTime dt) {
    final local = dt.toLocal();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$m-$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final animal = _detail;
    final records = animal?.measurements ?? const [];

    double? weightDelta;
    if (records.length >= 2) {
      weightDelta = records.first.predictedKg - records.last.predictedKg;
    }

    return Scaffold(
      appBar: AppBar(title: Text(animal?.tag ?? widget.initialTag)),
      body: _loading
          ? const Center(child: CupertinoActivityIndicator(radius: 14))
          : ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 40),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HigPageHeader(
                          title: animal?.tag ?? widget.initialTag,
                          subtitle: animal?.breed?.isNotEmpty == true
                              ? 'Breed: ${animal!.breed}'
                              : 'Registered cattle profile',
                          trailing: HigButton(
                            label: 'New Weighing',
                            icon: CupertinoIcons.viewfinder,
                            expand: false,
                            onPressed: widget.onWeighAnimal,
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: HigStatCard(
                                icon: CupertinoIcons.gauge,
                                tint: c.accent,
                                label: 'Latest Weight',
                                value: records.isNotEmpty
                                    ? records.first.predictedKg.toStringAsFixed(1)
                                    : '—',
                                unit: records.isNotEmpty ? 'kg' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: HigStatCard(
                                icon: CupertinoIcons.graph_circle_fill,
                                tint: c.indigo,
                                label: 'Net Change',
                                value: weightDelta != null
                                    ? '${weightDelta >= 0 ? '+' : ''}${weightDelta.toStringAsFixed(1)}'
                                    : '—',
                                unit: weightDelta != null ? 'kg' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (records.isEmpty)
                          HigSection(
                            padding: const EdgeInsets.all(28),
                            children: [
                              Column(
                                children: [
                                  Icon(
                                    CupertinoIcons.photo_on_rectangle,
                                    size: 36,
                                    color: c.secondaryLabel,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'No weight measurements recorded for this animal yet.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: c.secondaryLabel),
                                  ),
                                ],
                              ),
                            ],
                          )
                        else
                          HigSection(
                            header: 'Measurement History (${records.length})',
                            footer:
                                'Tap any entry to record or update a physical weighing-scale ground truth (kg).',
                            children: records.map((r) {
                              final diff = r.actualKg != null
                                  ? (r.predictedKg - r.actualKg!).abs()
                                  : null;
                              return HigRow(
                                icon: CupertinoIcons.calendar,
                                iconTint: c.indigo,
                                title:
                                    '${r.predictedKg.toStringAsFixed(1)} kg predicted',
                                subtitle: [
                                  _fmtDate(r.createdAt),
                                  'Sticker ${r.stickerCm.toStringAsFixed(1)} cm',
                                  if (r.actualKg != null)
                                    'Actual ${r.actualKg!.toStringAsFixed(1)} kg (±${diff!.toStringAsFixed(1)} kg)',
                                ].join(' • '),
                                trailing: Text(
                                  r.actualKg != null ? 'Edit Actual' : '+ Scale kg',
                                  style: TextStyle(
                                    color: c.accent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onTap: () => _promptActualWeight(r),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
