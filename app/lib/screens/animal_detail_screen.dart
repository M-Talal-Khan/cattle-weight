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
    final state = context.read<AppState>();
    final unit = state.weightUnit;
    final ctrl = TextEditingController(
      text: rec.actualKg != null
          ? unit.fromKg(rec.actualKg!).toStringAsFixed(unit.decimals)
          : '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Scale Weight'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Actual Scale Weight (${unit.symbol})',
            hintText: 'e.g. ${unit.fromKg(185.0).toStringAsFixed(unit.decimals)}',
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
        await state.saveActualWeight(
          measurementId: rec.id,
          actualKg: unit.toKg(val),
        );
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
    final state = context.watch<AppState>();
    final unit = state.weightUnit;
    final animal = _detail;
    final records = animal?.measurements ?? const [];
    final chronological = records.reversed
        .map((m) => unit.fromKg(m.predictedKg))
        .toList();

    double? weightDeltaUnit;
    if (records.length >= 2) {
      weightDeltaUnit = unit.fromKg(
        records.first.predictedKg - records.last.predictedKg,
      );
    }

    final latestConverted = records.isNotEmpty
        ? unit.fromKg(records.first.predictedKg)
        : null;

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 16.0 : 26.0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(animal?.tag ?? widget.initialTag)),
      body: AuroraBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CupertinoActivityIndicator(radius: 14))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      18,
                      horizontalPad,
                      52,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              HigPageHeader(
                                eyebrow: 'Animal Profile',
                                title: animal?.tag ?? widget.initialTag,
                                subtitle: animal?.breed?.isNotEmpty == true
                                    ? 'Breed: ${animal!.breed}'
                                    : 'Weight history in ${unit.fullName.toLowerCase()}',
                                trailing: HigButton(
                                  label: 'Weigh This Animal',
                                  icon: CupertinoIcons.viewfinder_circle_fill,
                                  expand: false,
                                  height: isMobile ? 42 : 48,
                                  onPressed: widget.onWeighAnimal,
                                ),
                              ),
                              LayoutBuilder(
                                builder: (ctx, cns) {
                                  final wide = cns.maxWidth >= 560;
                                  final c1 = HigStatCard(
                                    icon: CupertinoIcons.gauge,
                                    tint: c.accent,
                                    label: 'Latest Weight',
                                    value: latestConverted != null
                                        ? latestConverted.toStringAsFixed(
                                            unit.decimals,
                                          )
                                        : '—',
                                    numericValue: latestConverted,
                                    decimals: unit.decimals,
                                    unit: latestConverted != null
                                        ? unit.symbol
                                        : null,
                                  );
                                  final c2 = HigStatCard(
                                    icon: CupertinoIcons.graph_circle_fill,
                                    tint: c.indigo,
                                    label: 'Total Change',
                                    value: weightDeltaUnit != null
                                        ? '${weightDeltaUnit >= 0 ? '+' : ''}${weightDeltaUnit.toStringAsFixed(unit.decimals)}'
                                        : '—',
                                    unit: weightDeltaUnit != null
                                        ? unit.symbol
                                        : null,
                                  );
                                  final c3 = HigStatCard(
                                    icon: CupertinoIcons.layers_alt_fill,
                                    tint: c.cyan,
                                    label: 'Saved Weighings',
                                    value: '${records.length}',
                                    numericValue: records.length.toDouble(),
                                  );
                                  if (wide) {
                                    return Row(
                                      children: [
                                        Expanded(child: c1),
                                        const SizedBox(width: 16),
                                        Expanded(child: c2),
                                        const SizedBox(width: 16),
                                        Expanded(child: c3),
                                      ],
                                    );
                                  }
                                  return Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(child: c1),
                                          const SizedBox(width: 12),
                                          Expanded(child: c2),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: c3,
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 24),
                              HigSection(
                                header: 'Weight Growth (${unit.symbol})',
                                padding: EdgeInsets.all(isMobile ? 16 : 22),
                                children: [
                                  AnimatedWeightSplineChart(
                                    values: chronological,
                                    height: 185,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              if (records.isNotEmpty)
                                HigSection(
                                  header: 'Weighing History (${records.length})',
                                  footer:
                                      'Tap any record to log or update an actual scale checkup weight (${unit.symbol}).',
                                  children: records.map((r) {
                                    final diffKg = r.actualKg != null
                                        ? (r.predictedKg - r.actualKg!).abs()
                                        : null;
                                    return HigRow(
                                      icon: CupertinoIcons.calendar,
                                      iconTint: c.indigo,
                                      title:
                                          '${unit.formatKg(r.predictedKg)} estimated',
                                      subtitle: [
                                        _fmtDate(r.createdAt),
                                        'Sticker ${r.stickerCm.toStringAsFixed(1)} cm',
                                        if (r.actualKg != null)
                                          'Scale ${unit.formatKg(r.actualKg!)} (±${unit.formatKg(diffKg!)})',
                                      ].join('  •  '),
                                      trailing: Text(
                                        r.actualKg != null
                                            ? 'Edit Scale'
                                            : '+ Add Scale',
                                        style: TextStyle(
                                          color: c.accent,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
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
                ),
        ),
      ),
    );
  }
}
