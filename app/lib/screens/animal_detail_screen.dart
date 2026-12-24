import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import '../widgets/weight_dialogs.dart';

/// Shared Add / Edit Cattle Profile dialog used by both My Herd and Animal Detail.
/// When creating a new animal (`existing == null`), also lets the user enter an
/// optional Starting / Current Real Weight in the same step (zero multi-screen hunting).
Future<Animal?> showAnimalProfileFormDialog(
  BuildContext context, {
  Animal? existing,
  VoidCallback? onDeleted,
  bool allowInitialWeight = true,
}) async {
  final state = context.read<AppState>();
  final unit = state.weightUnit;
  final tagCtrl = TextEditingController(text: existing?.tag ?? '');
  final breedCtrl = TextEditingController(text: existing?.breed ?? '');
  final initialWeightCtrl = TextEditingController();
  final targetCtrl = TextEditingController(
    text: existing?.targetWeightKg != null
        ? unit
              .fromKg(existing!.targetWeightKg!)
              .toStringAsFixed(unit.decimals)
        : '',
  );
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');

  var initialWeightDate = DateTime.now();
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
                    if (existing == null && allowInitialWeight) ...[
                      const SizedBox(height: 14),
                      ValidatedWeightField(
                        controller: initialWeightCtrl,
                        unit: unit,
                        allowEmpty: true,
                        labelText:
                            'Current / Starting Weight (${unit.symbol}, Optional)',
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: initialWeightDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 1),
                            ),
                          );
                          if (picked != null) {
                            setModalState(() {
                              initialWeightDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                initialWeightDate.hour,
                                initialWeightDate.minute,
                              );
                            });
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.calendar,
                                size: 14,
                                color: c.accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Starting weight date: ${initialWeightDate.year}-${initialWeightDate.month.toString().padLeft(2, '0')}-${initialWeightDate.day.toString().padLeft(2, '0')} (Change)',
                                style: TextStyle(
                                  color: c.accent,
                                  fontSize: 12.3,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ValidatedWeightField(
                      controller: targetCtrl,
                      unit: unit,
                      allowEmpty: true,
                      hintKg: 400.0,
                      labelText:
                          'Target Sale / Market Weight (${unit.symbol}, Optional)',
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
                    final parsedTarget = parseCattleWeightInput(
                      rawTarget,
                      unit,
                      allowEmpty: true,
                    );
                    if (!parsedTarget.isValid) {
                      setModalState(() => formError = parsedTarget.error);
                      return;
                    }
                    targetKg = parsedTarget.weightKg;
                  }

                  double? initialKg;
                  final rawInit = initialWeightCtrl.text.trim();
                  if (existing == null && allowInitialWeight && rawInit.isNotEmpty) {
                    final parsedInit = parseCattleWeightInput(
                      rawInit,
                      unit,
                      allowEmpty: true,
                    );
                    if (!parsedInit.isValid) {
                      setModalState(() => formError = parsedInit.error);
                      return;
                    }
                    initialKg = parsedInit.weightKg;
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
                    if (created != null) {
                      if (initialKg != null) {
                        await state.addManualMeasurement(
                          animalId: created.id,
                          weightKg: initialKg,
                          notes: 'Starting weight',
                          recordedAt: initialWeightDate,
                        );
                      }
                      if (ctx.mounted) {
                        Navigator.pop(ctx, created);
                      }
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
    final saved = await showLogRealWeightDialog(
      context,
      preselectedAnimalId: widget.animalId,
    );
    if (saved != null && mounted) {
      await _load();
    }
  }

  Future<void> _openMeasurementSheet(MeasurementRecord rec) async {
    final changed = await showLogRealWeightDialog(
      context,
      existingRecord: rec,
      onViewPhoto: _viewSavedPhoto,
      onCreateNewAnimal: (ctx) =>
          showAnimalProfileFormDialog(ctx, allowInitialWeight: false),
    );
    if (changed != null && mounted) {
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
        .map((m) => unit.fromKg(m.effectiveKg))
        .toList();
    final scaleOverlay = chronologicalRecords
        .map(
          (m) => (!m.isManual && m.actualKg != null)
              ? unit.fromKg(m.predictedKg)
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
            TextButton.icon(
              onPressed: _editProfile,
              icon: Icon(CupertinoIcons.pencil, size: 16, color: c.accent),
              label: Text(
                'Edit Profile',
                style: TextStyle(
                  color: c.accent,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 6),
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
                                      label: '+ Log Real Weight',
                                      icon: CupertinoIcons.plus_circle,
                                      secondary: true,
                                      expand: false,
                                      height: isMobile ? 42 : 46,
                                      onPressed: _showLogManualWeightDialog,
                                    ),
                                    HigButton(
                                      label: 'Weigh With Photo',
                                      icon: CupertinoIcons.viewfinder,
                                      expand: false,
                                      height: isMobile ? 42 : 46,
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
                                  final perCheckConv =
                                      animal?.avgGainPerCheckupKg != null
                                      ? unit.fromKg(
                                          animal!.avgGainPerCheckupKg!,
                                        )
                                      : null;
                                  final c3 = HigStatCard(
                                    icon: CupertinoIcons.arrow_up_right_circle,
                                    tint: c.cyan,
                                    label: adgConverted != null
                                        ? 'Daily Gain (ADG)'
                                        : 'Avg Change / Checkup',
                                    value: adgConverted != null
                                        ? '${adgConverted >= 0 ? '+' : ''}${adgConverted.toStringAsFixed(adgDec)}'
                                        : (perCheckConv != null
                                              ? '${perCheckConv >= 0 ? '+' : ''}${perCheckConv.toStringAsFixed(unit.decimals)}'
                                              : '—'),
                                    unit: adgConverted != null
                                        ? '${unit.symbol}/d'
                                        : (perCheckConv != null
                                              ? unit.symbol
                                              : null),
                                    caption: adgConverted != null
                                        ? 'Average daily growth rate'
                                        : (records.length >= 2
                                              ? 'Log on 2+ days for daily rate'
                                              : 'Log 2+ weights to track gain'),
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
                                        label: '+ Log Real Weight',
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
                                      'Tap any row to log a real physical weight, fix a weight/date, view the photo, or add notes.',
                                  children: List.generate(records.length, (i) {
                                    final r = records[i];
                                    final older = (i + 1 < records.length)
                                        ? records[i + 1]
                                        : null;
                                    final stepDiffKg = older != null
                                        ? (r.effectiveKg - older.effectiveKg)
                                        : null;
                                    final scaleErrKg =
                                        (!r.isManual && r.actualKg != null)
                                        ? (r.predictedKg - r.actualKg!).abs()
                                        : null;
                                    final needsRealWeight =
                                        !r.isManual && r.actualKg == null;

                                    final details = <String>[
                                      _fmtDate(r.createdAt),
                                      r.isManual
                                          ? 'Real weight logged'
                                          : 'Photo · ${r.stickerCm.toStringAsFixed(1)} cm sticker',
                                      if (!r.isManual && r.actualKg != null)
                                        'AI ${unit.formatKg(r.predictedKg)} (±${unit.formatKg(scaleErrKg!)} diff)',
                                      if (r.notes != null &&
                                          r.notes!.isNotEmpty)
                                        r.notes!,
                                    ];

                                    return HigRow(
                                      icon: r.isManual || r.actualKg != null
                                          ? CupertinoIcons.checkmark_seal_fill
                                          : CupertinoIcons.camera_viewfinder,
                                      iconTint: r.isManual || r.actualKg != null
                                          ? c.amber
                                          : c.indigo,
                                      title: r.isManual
                                          ? '${unit.formatKg(r.effectiveKg)} (Real)'
                                          : (r.actualKg != null
                                                ? '${unit.formatKg(r.actualKg!)} (Real)'
                                                : '${unit.formatKg(r.predictedKg)} (Photo est.)'),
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
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: needsRealWeight
                                                  ? c.accentSubtle
                                                  : c.surfaceWell,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              needsRealWeight
                                                  ? '+ Real Weight'
                                                  : 'Edit',
                                              style: TextStyle(
                                                color: needsRealWeight
                                                    ? c.accent
                                                    : c.secondaryLabel,
                                                fontSize: 12.2,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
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
