import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';

/// Shared Add / Edit Cattle Profile dialog used by both My Herd and Animal Detail.
/// Returns the created/updated [Animal], or `null` if cancelled / deleted.
Future<Animal?> showAnimalProfileFormDialog(
  BuildContext context, {
  Animal? existing,
  VoidCallback? onDeleted,
}) async {
  final state = context.read<AppState>();
  final unit = state.weightUnit;
  final tagCtrl = TextEditingController(text: existing?.tag ?? '');
  final breedCtrl = TextEditingController(text: existing?.breed ?? '');
  final targetCtrl = TextEditingController(
    text: existing?.targetWeightKg != null
        ? unit
              .fromKg(existing!.targetWeightKg!)
              .toStringAsFixed(unit.decimals)
        : '',
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');

  String? selectedCategory = existing?.category;
  AnimalStatus selectedStatus = existing?.status ?? AnimalStatus.active;
  String? formError;

  final result = await showDialog<Animal?>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final c = HigColors.of(ctx);
          return AlertDialog(
            backgroundColor: c.cardSolid,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(
              existing == null ? 'Add Cattle Profile' : 'Edit ${existing.tag}',
              style: TextStyle(
                color: c.label,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (formError != null) ...[
                      HigBanner(message: formError!),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: tagCtrl,
                      autofocus: existing == null,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Ear Tag / Name *',
                        hintText: 'e.g. COW-104 or BULL-12',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Category (Optional)',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 12.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final cat in kCattleCategories)
                          _ChoicePill(
                            label: cat,
                            selected: selectedCategory == cat,
                            onTap: () => setModalState(() {
                              selectedCategory = selectedCategory == cat
                                  ? null
                                  : cat;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: breedCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Breed (Optional)',
                        hintText: 'e.g. Sahiwal, Brahman, Cholistani, Crossbred',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: targetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText:
                            'Target Sale / Market Weight (${unit.symbol}, Optional)',
                        hintText:
                            'e.g. ${unit.fromKg(400.0).toStringAsFixed(unit.decimals)}',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Herd Status',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 12.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final st in AnimalStatus.values)
                          _ChoicePill(
                            label: st.label,
                            selected: selectedStatus == st,
                            onTap: () =>
                                setModalState(() => selectedStatus = st),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: notesCtrl,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Management Notes (Optional)',
                        hintText: 'Pen, feed ration, purchase or health notes...',
                      ),
                    ),
                    if (existing != null) ...[
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: c.red,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                          onPressed: () async {
                            final confirmed = await _confirmDeleteAnimalDialog(
                              ctx,
                              existing,
                            );
                            if (confirmed == null) return;
                            final ok = await state.deleteAnimal(
                              existing.id,
                              deleteMeasurements: confirmed,
                            );
                            if (ok && ctx.mounted) {
                              Navigator.pop(ctx, null);
                              onDeleted?.call();
                            }
                          },
                          icon: const Icon(CupertinoIcons.trash, size: 15),
                          label: const Text(
                            'Delete Animal Profile',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final cleanTag = tagCtrl.text.trim();
                  if (cleanTag.isEmpty) {
                    setModalState(() => formError = 'Enter an ear tag or name.');
                    return;
                  }
                  double? targetKg;
                  final rawTarget = targetCtrl.text.trim();
                  if (rawTarget.isNotEmpty) {
                    final parsed = double.tryParse(rawTarget);
                    if (parsed == null || parsed <= 0) {
                      setModalState(
                        () => formError =
                            'Enter a valid positive target weight in ${unit.symbol}.',
                      );
                      return;
                    }
                    targetKg = unit.toKg(parsed);
                  }

                  if (existing == null) {
                    final created = await state.createAnimal(
                      tag: cleanTag,
                      breed: breedCtrl.text.trim(),
                      category: selectedCategory,
                      status: selectedStatus,
                      targetWeightKg: targetKg,
                      notes: notesCtrl.text.trim(),
                    );
                    if (created != null && ctx.mounted) {
                      Navigator.pop(ctx, created);
                    } else {
                      setModalState(
                        () => formError =
                            state.errorMessage ?? 'Could not save animal.',
                      );
                    }
                  } else {
                    final updated = await state.updateAnimal(
                      animalId: existing.id,
                      payload: {
                        'tag': cleanTag,
                        'breed': breedCtrl.text.trim().isEmpty
                            ? null
                            : breedCtrl.text.trim(),
                        'category': selectedCategory,
                        'status': selectedStatus.apiKey,
                        'target_weight_kg': targetKg,
                        'notes': notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
                      },
                    );
                    if (updated != null && ctx.mounted) {
                      Navigator.pop(ctx, updated);
                    } else {
                      setModalState(
                        () => formError =
                            state.errorMessage ?? 'Could not update animal.',
                      );
                    }
                  }
                },
                child: Text(existing == null ? 'Save Animal' : 'Save Changes'),
              ),
            ],
          );
        },
      );
    },
  );

  return result;
}

Future<bool?> _confirmDeleteAnimalDialog(
  BuildContext context,
  Animal animal,
) async {
  var alsoDeleteRecords = false;
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setLocal) {
          final c = HigColors.of(ctx);
          return AlertDialog(
            backgroundColor: c.cardSolid,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text('Delete ${animal.tag}?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This removes ${animal.tag} from your herd list.',
                  style: TextStyle(color: c.secondaryLabel, height: 1.45),
                ),
                if (animal.measurementCount > 0) ...[
                  const SizedBox(height: 14),
                  CheckboxListTile(
                    value: alsoDeleteRecords,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (v) =>
                        setLocal(() => alsoDeleteRecords = v ?? false),
                    title: Text(
                      'Also delete its ${animal.measurementCount} weighing record${animal.measurementCount == 1 ? '' : 's'}',
                      style: TextStyle(color: c.label, fontSize: 13.8),
                    ),
                    subtitle: Text(
                      'Leave unchecked to keep past weighings as unlinked records.',
                      style: TextStyle(color: c.tertiaryLabel, fontSize: 12.2),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.red),
                onPressed: () => Navigator.pop(ctx, alsoDeleteRecords),
                child: const Text('Delete'),
              ),
            ],
          );
        },
      );
    },
  );
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.accentSubtle : c.surfaceWell,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? c.accent : c.separator,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          selected ? '✓ $label' : label,
          style: TextStyle(
            color: selected ? c.accent : c.secondaryLabel,
            fontSize: 12.8,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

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

  Future<void> _editProfile() async {
    final current = _detail;
    if (current == null) return;
    var deleted = false;
    final updated = await showAnimalProfileFormDialog(
      context,
      existing: current,
      onDeleted: () => deleted = true,
    );
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop();
      return;
    }
    if (updated != null) {
      await _load();
    }
  }

  Future<void> _showLogManualWeightDialog() async {
    final state = context.read<AppState>();
    final unit = state.weightUnit;
    final weightCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var selectedDate = DateTime.now();
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            final c = HigColors.of(ctx);
            final dateLabel =
                '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
            return AlertDialog(
              backgroundColor: c.cardSolid,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Log Manual Scale Weight'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Record a physical scale or purchase starting weight onto ${_detail?.tag ?? widget.initialTag}\'s growth timeline.',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (err != null) ...[
                        HigBanner(message: err!),
                        const SizedBox(height: 10),
                      ],
                      TextField(
                        controller: weightCtrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Weight (${unit.symbol}) *',
                          hintText:
                              'e.g. ${unit.fromKg(285.0).toStringAsFixed(unit.decimals)}',
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 1),
                            ),
                          );
                          if (picked != null) {
                            final now = DateTime.now();
                            setLocal(() {
                              selectedDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                now.hour,
                                now.minute,
                              );
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceWell,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.calendar,
                                size: 17,
                                color: c.accent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Weighing Date: $dateLabel',
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                'Change',
                                style: TextStyle(
                                  color: c.accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Checkup Note (Optional)',
                          hintText: 'e.g. Purchase weight, Morning scale check',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final parsed = double.tryParse(weightCtrl.text.trim());
                    if (parsed == null || parsed <= 0) {
                      setLocal(
                        () => err =
                            'Enter a valid weight in ${unit.symbol}.',
                      );
                      return;
                    }
                    final created = await state.addManualMeasurement(
                      animalId: widget.animalId,
                      weightKg: unit.toKg(parsed),
                      notes: notesCtrl.text.trim(),
                      recordedAt: selectedDate,
                    );
                    if (created != null && ctx.mounted) {
                      Navigator.pop(ctx, true);
                    } else {
                      setLocal(
                        () => err =
                            state.errorMessage ?? 'Could not save weight.',
                      );
                    }
                  },
                  child: const Text('Log Weight'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _openMeasurementSheet(MeasurementRecord rec) async {
    final state = context.read<AppState>();
    final unit = state.weightUnit;
    final scaleCtrl = TextEditingController(
      text: rec.actualKg != null
          ? unit.fromKg(rec.actualKg!).toStringAsFixed(unit.decimals)
          : '',
    );
    final noteCtrl = TextEditingController(text: rec.notes ?? '');
    int? targetAnimalId = rec.animalId;

    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final c = HigColors.of(ctx);
            final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
            return Container(
              padding: EdgeInsets.fromLTRB(22, 16, 22, 24 + bottomInset),
              decoration: BoxDecoration(
                color: c.cardSolid,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                top: false,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: c.separator,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rec.isManual
                                        ? 'Manual Scale Entry'
                                        : 'Photo Weighing Record',
                                    style: TextStyle(
                                      color: c.accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${unit.formatKg(rec.predictedKg)}  ·  ${_fmtDate(rec.createdAt)}',
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 18.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!rec.isManual)
                              TextButton.icon(
                                onPressed: () => _viewSavedPhoto(rec),
                                icon: Icon(
                                  CupertinoIcons.photo,
                                  size: 16,
                                  color: c.accent,
                                ),
                                label: const Text('View Photo'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (!rec.isManual) ...[
                          TextField(
                            controller: scaleCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText:
                                  'Actual Physical Scale Checkup (${unit.symbol}, Optional)',
                              hintText:
                                  'Leave blank if not weighed on a scale',
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: noteCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Weighing Note (Optional)',
                            hintText:
                                'e.g. Before morning feed, Deworming checkup',
                          ),
                        ),
                        if (state.animals.length > 1) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int?>(
                            initialValue: targetAnimalId,
                            decoration: const InputDecoration(
                              labelText: 'Assigned Cattle Ear Tag',
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Unlinked (Quick Weigh)'),
                              ),
                              for (final a in state.animals)
                                DropdownMenuItem<int?>(
                                  value: a.id,
                                  child: Text(
                                    a.breed != null && a.breed!.isNotEmpty
                                        ? '${a.tag} (${a.breed})'
                                        : a.tag,
                                  ),
                                ),
                            ],
                            onChanged: (val) =>
                                setSheet(() => targetAnimalId = val),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: c.red,
                              ),
                              onPressed: () async {
                                final ok = await state.deleteMeasurementRecord(
                                  rec.id,
                                );
                                if (ok && ctx.mounted) {
                                  Navigator.pop(ctx, true);
                                }
                              },
                              icon: const Icon(CupertinoIcons.trash, size: 16),
                              label: const Text('Delete'),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () async {
                                double? scaleKg;
                                final rawScale = scaleCtrl.text.trim();
                                if (!rec.isManual && rawScale.isNotEmpty) {
                                  final parsed = double.tryParse(rawScale);
                                  if (parsed == null || parsed <= 0) return;
                                  scaleKg = unit.toKg(parsed);
                                }
                                final payload = <String, dynamic>{
                                  'notes': noteCtrl.text.trim().isEmpty
                                      ? null
                                      : noteCtrl.text.trim(),
                                  'animal_id': targetAnimalId,
                                  if (!rec.isManual) 'actual_kg': scaleKg,
                                };
                                final updated = await state
                                    .updateMeasurementRecord(
                                      measurementId: rec.id,
                                      payload: payload,
                                    );
                                if (updated != null && ctx.mounted) {
                                  Navigator.pop(ctx, true);
                                }
                              },
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (changed == true && mounted) {
      await _load();
    }
  }

  Future<void> _viewSavedPhoto(MeasurementRecord rec) async {
    final bytes = await context.read<AppState>().fetchMeasurementImage(rec.id);
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Original photo is no longer on disk.')),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return Dialog(
          backgroundColor: c.cardSolid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Weighing Photo · ${_fmtDate(rec.createdAt)}',
                          style: TextStyle(
                            color: c.label,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(CupertinoIcons.xmark, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 460),
                      child: InteractiveViewer(
                        child: Image.memory(bytes, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _fmtDate(DateTime dt) {
    final local = dt.toLocal();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$m-$d $hh:$mm';
  }

  String _fmtShortDate(DateTime dt) {
    final local = dt.toLocal();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '${local.year}-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final unit = state.weightUnit;
    final animal = _detail;
    final records = animal?.measurements ?? const [];
    final chronologicalRecords = records.reversed.toList();
    final chronological = chronologicalRecords
        .map((m) => unit.fromKg(m.predictedKg))
        .toList();
    final scaleOverlay = chronologicalRecords
        .map(
          (m) => (!m.isManual && m.actualKg != null)
              ? unit.fromKg(m.actualKg!)
              : null,
        )
        .toList();

    final latestConverted = animal?.latestWeightKg != null
        ? unit.fromKg(animal!.latestWeightKg!)
        : null;
    final gainConverted = animal?.totalGainKg != null
        ? unit.fromKg(animal!.totalGainKg!)
        : null;
    final adgConverted = animal?.avgDailyGainKg != null
        ? unit.fromKg(animal!.avgDailyGainKg!)
        : null;
    final targetConverted = animal?.targetWeightKg != null
        ? unit.fromKg(animal!.targetWeightKg!)
        : null;
    final targetPct = animal?.targetProgress;

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 16.0 : 26.0;

    final eyebrowParts = <String>[
      if (animal?.category != null && animal!.category!.isNotEmpty)
        animal.category!
      else
        'Animal Profile',
      if (animal != null) animal.status.label,
    ];

    final subtitleParts = <String>[
      if (animal?.breed != null && animal!.breed!.isNotEmpty)
        'Breed: ${animal.breed}',
      if (records.isNotEmpty)
        'Last weighed ${_fmtShortDate(records.first.createdAt)}'
      else
        'No weighings recorded yet',
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(animal?.tag ?? widget.initialTag),
        actions: [
          if (animal != null)
            IconButton(
              tooltip: 'Edit Profile',
              onPressed: _editProfile,
              icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 19),
            ),
        ],
      ),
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
                      56,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1140),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              HigPageHeader(
                                eyebrow: eyebrowParts.join('  ·  '),
                                title: animal?.tag ?? widget.initialTag,
                                subtitle: subtitleParts.join('  •  '),
                                trailing: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    HigButton(
                                      label: 'Edit',
                                      icon: CupertinoIcons.pencil,
                                      secondary: true,
                                      expand: false,
                                      height: isMobile ? 40 : 46,
                                      onPressed: _editProfile,
                                    ),
                                    HigButton(
                                      label: 'Log Scale',
                                      icon: CupertinoIcons.plus_circle,
                                      secondary: true,
                                      expand: false,
                                      height: isMobile ? 40 : 46,
                                      onPressed: _showLogManualWeightDialog,
                                    ),
                                    HigButton(
                                      label: 'Weigh Photo',
                                      icon: CupertinoIcons.viewfinder,
                                      expand: false,
                                      height: isMobile ? 40 : 46,
                                      onPressed: widget.onWeighAnimal,
                                    ),
                                  ],
                                ),
                              ),

                              if (animal?.notes != null &&
                                  animal!.notes!.isNotEmpty) ...[
                                GestureDetector(
                                  onTap: _editProfile,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.surfaceWell,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.doc_text,
                                          size: 17,
                                          color: c.accent,
                                        ),
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Text(
                                            animal.notes!,
                                            style: TextStyle(
                                              color: c.label,
                                              fontSize: 13.8,
                                              height: 1.42,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          CupertinoIcons.pencil,
                                          size: 14,
                                          color: c.tertiaryLabel,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                              ],

                              // 4 Livestock Performance Cards
                              LayoutBuilder(
                                builder: (ctx, cns) {
                                  final wide = cns.maxWidth >= 760;
                                  final c1 = HigStatCard(
                                    icon: CupertinoIcons.gauge,
                                    tint: c.accent,
                                    label: 'Current Weight',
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
                                    caption: animal?.daysSinceWeighed != null
                                        ? (animal!.daysSinceWeighed == 0
                                              ? 'Weighed today'
                                              : '${animal.daysSinceWeighed}d since weigh-in')
                                        : 'Not weighed yet',
                                  );

                                  final c2 = HigStatCard(
                                    icon: CupertinoIcons.graph_circle_fill,
                                    tint: c.indigo,
                                    label: 'Total Gain',
                                    value: gainConverted != null
                                        ? '${gainConverted >= 0 ? '+' : ''}${gainConverted.toStringAsFixed(unit.decimals)}'
                                        : '—',
                                    unit: gainConverted != null
                                        ? unit.symbol
                                        : null,
                                    caption: animal?.startingWeightKg != null
                                        ? 'Start ${unit.formatKg(animal!.startingWeightKg!)}'
                                        : 'Need 2+ weighings',
                                  );

                                  final adgDec = unit.decimals + 1;
                                  final c3 = HigStatCard(
                                    icon: CupertinoIcons.arrow_up_right_circle,
                                    tint: c.cyan,
                                    label: 'Daily Gain (ADG)',
                                    value: adgConverted != null
                                        ? '${adgConverted >= 0 ? '+' : ''}${adgConverted.toStringAsFixed(adgDec)}'
                                        : '—',
                                    unit: adgConverted != null
                                        ? '${unit.symbol}/d'
                                        : null,
                                    caption: adgConverted != null
                                        ? 'Average daily rate'
                                        : (records.length >= 2
                                              ? 'Same-day weighings'
                                              : 'Log across 2+ days'),
                                  );

                                  final c4 = HigStatCard(
                                    icon: CupertinoIcons.flag_fill,
                                    tint: c.amber,
                                    label: 'Target Weight',
                                    value: targetConverted != null
                                        ? targetConverted.toStringAsFixed(
                                            unit.decimals,
                                          )
                                        : 'Set Goal',
                                    unit: targetConverted != null
                                        ? unit.symbol
                                        : null,
                                    caption: targetPct != null
                                        ? '${(targetPct * 100).round()}% reached${animal?.estimatedDaysToTarget != null && animal!.estimatedDaysToTarget! > 0 ? ' · ~${animal.estimatedDaysToTarget}d left' : (animal?.targetReached == true ? ' · Goal met' : '')}'
                                        : 'Tap to set target',
                                    onTap: _editProfile,
                                  );

                                  if (wide) {
                                    return Row(
                                      children: [
                                        Expanded(child: c1),
                                        const SizedBox(width: 14),
                                        Expanded(child: c2),
                                        const SizedBox(width: 14),
                                        Expanded(child: c3),
                                        const SizedBox(width: 14),
                                        Expanded(child: c4),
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
                                      Row(
                                        children: [
                                          Expanded(child: c3),
                                          const SizedBox(width: 12),
                                          Expanded(child: c4),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              ),

                              if (targetPct != null &&
                                  animal?.targetWeightKg != null &&
                                  animal?.latestWeightKg != null) ...[
                                const SizedBox(height: 16),
                                _TargetProgressBanner(
                                  animal: animal!,
                                  unit: unit,
                                  onEdit: _editProfile,
                                ),
                              ],

                              const SizedBox(height: 24),
                              HigSection(
                                header:
                                    'Weight Growth Curve (${unit.symbol})',
                                padding: EdgeInsets.all(isMobile ? 16 : 22),
                                footer: scaleOverlay.any((v) => v != null) ||
                                        targetConverted != null
                                    ? [
                                        'Solid curve: Estimated / logged weights',
                                        if (scaleOverlay.any((v) => v != null))
                                          'Amber rings: Physical scale checkups',
                                        if (targetConverted != null)
                                          'Dashed line: Target (${unit.formatKg(animal!.targetWeightKg!)})',
                                      ].join('  •  ')
                                    : null,
                                children: [
                                  AnimatedWeightSplineChart(
                                    values: chronological,
                                    secondaryValues: scaleOverlay,
                                    targetValue: targetConverted,
                                    startLabel: chronologicalRecords.isNotEmpty
                                        ? _fmtShortDate(
                                            chronologicalRecords.first.createdAt,
                                          )
                                        : null,
                                    endLabel: chronologicalRecords.length >= 2
                                        ? _fmtShortDate(
                                            chronologicalRecords.last.createdAt,
                                          )
                                        : null,
                                    emptyMessage:
                                        'Weigh this animal with a photo or log a starting scale weight to start tracking growth.',
                                    height: 195,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 24),
                              if (records.isEmpty)
                                BentoTile(
                                  eyebrow: 'Start Weight Tracking',
                                  title: 'No Weighings Logged Yet',
                                  subtitle:
                                      'Snap a side-view photo with your yellow reference sticker, or log a starting purchase/scale weight to track daily gain.',
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      HigButton(
                                        label: 'Weigh With Photo',
                                        icon: CupertinoIcons.viewfinder,
                                        expand: false,
                                        onPressed: widget.onWeighAnimal,
                                      ),
                                      HigButton(
                                        label: 'Log Scale Weight',
                                        icon: CupertinoIcons.plus_circle,
                                        secondary: true,
                                        expand: false,
                                        onPressed: _showLogManualWeightDialog,
                                      ),
                                    ],
                                  ),
                                )
                              else
                                HigSection(
                                  header: 'Weighing History (${records.length})',
                                  footer:
                                      'Tap any record to view the photo, log a physical scale checkup, add notes, or manage the entry.',
                                  children: List.generate(records.length, (i) {
                                    final r = records[i];
                                    final older = (i + 1 < records.length)
                                        ? records[i + 1]
                                        : null;
                                    final stepDiffKg = older != null
                                        ? (r.predictedKg - older.predictedKg)
                                        : null;
                                    final scaleErrKg =
                                        (!r.isManual && r.actualKg != null)
                                        ? (r.predictedKg - r.actualKg!).abs()
                                        : null;

                                    final details = <String>[
                                      _fmtDate(r.createdAt),
                                      r.isManual
                                          ? 'Manual scale log'
                                          : 'Photo · ${r.stickerCm.toStringAsFixed(1)} cm sticker',
                                      if (!r.isManual && r.actualKg != null)
                                        'Scale ${unit.formatKg(r.actualKg!)} (±${unit.formatKg(scaleErrKg!)})',
                                      if (r.notes != null &&
                                          r.notes!.isNotEmpty)
                                        r.notes!,
                                    ];

                                    return HigRow(
                                      icon: r.isManual
                                          ? CupertinoIcons.checkmark_seal_fill
                                          : CupertinoIcons.camera_viewfinder,
                                      iconTint: r.isManual
                                          ? c.amber
                                          : c.indigo,
                                      title: unit.formatKg(r.predictedKg),
                                      subtitle: details.join('  •  '),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (stepDiffKg != null) ...[
                                            _DeltaChip(
                                              deltaKg: stepDiffKg,
                                              unit: unit,
                                            ),
                                            const SizedBox(width: 8),
                                          ],
                                          Icon(
                                            CupertinoIcons.ellipsis_circle,
                                            size: 18,
                                            color: c.accent,
                                          ),
                                        ],
                                      ),
                                      onTap: () => _openMeasurementSheet(r),
                                    );
                                  }),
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

class _TargetProgressBanner extends StatelessWidget {
  const _TargetProgressBanner({
    required this.animal,
    required this.unit,
    required this.onEdit,
  });

  final Animal animal;
  final WeightUnit unit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final pct = animal.targetProgress ?? 0.0;
    final remKg = (animal.targetWeightKg! - animal.latestWeightKg!);
    final reached = remKg <= 0;

    return GestureDetector(
      onTap: onEdit,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: c.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  reached
                      ? CupertinoIcons.checkmark_seal_fill
                      : CupertinoIcons.flag_fill,
                  size: 16,
                  color: reached ? c.amber : c.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reached
                        ? 'Target Weight Reached (${unit.formatKg(animal.targetWeightKg!)})'
                        : 'Progress to Target (${unit.formatKg(animal.latestWeightKg!)} / ${unit.formatKg(animal.targetWeightKg!)})',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 14.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${(pct * 100).round()}%',
                  style: TextStyle(
                    color: reached ? c.amber : c.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                backgroundColor: c.surfaceWell,
                valueColor: AlwaysStoppedAnimation<Color>(
                  reached ? c.amber : c.accent,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              reached
                  ? 'Ready for market checkup or status update.'
                  : '${unit.formatKg(remKg)} remaining${animal.estimatedDaysToTarget != null && animal.estimatedDaysToTarget! > 0 ? '  •  Estimated ~${animal.estimatedDaysToTarget} days at current daily gain' : ''}',
              style: TextStyle(color: c.secondaryLabel, fontSize: 12.8),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.deltaKg, required this.unit});

  final double deltaKg;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final conv = unit.fromKg(deltaKg);
    final positive = conv >= 0;
    final tint = conv.abs() < 0.05
        ? c.secondaryLabel
        : (positive ? c.accent : c.amber);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '${positive ? '+' : ''}${conv.toStringAsFixed(unit.decimals)} ${unit.symbol}',
        style: TextStyle(
          color: tint,
          fontSize: 12.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
