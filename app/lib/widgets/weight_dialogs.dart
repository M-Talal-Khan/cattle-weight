import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';

/// Result of parsing & validating a user-typed cattle weight string.
class ParsedWeightInput {
  const ParsedWeightInput({this.weightKg, this.error});

  final double? weightKg;
  final String? error;

  bool get isValid => error == null;
}

/// HCI-friendly parser: accepts commas (`180,5`), strips accidental trailing unit
/// text (`180 kg`), converts from [unit] to canonical kg, and enforces realistic
/// cattle weight bounds (15 kg – 2,000 kg) with actionable human error messages.
ParsedWeightInput parseCattleWeightInput(
  String raw,
  WeightUnit unit, {
  bool allowEmpty = false,
  double minKg = 15.0,
  double maxKg = 2000.0,
}) {
  var cleaned = raw.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) {
    return allowEmpty
        ? const ParsedWeightInput()
        : ParsedWeightInput(
            error:
                'Enter a weight in ${unit.symbol} (e.g. ${unit.fromKg(240.0).toStringAsFixed(unit.decimals)}).',
          );
  }

  // Strip accidental trailing unit word if user typed e.g. "240 kg" or "6 maund"
  cleaned = cleaned
      .replaceFirst(
        RegExp(r'\s*(kg|kgs|lb|lbs|maunds?|mann|st|q)\s*$', caseSensitive: false),
        '',
      )
      .trim();

  final val = double.tryParse(cleaned);
  if (val == null) {
    return ParsedWeightInput(
      error:
          'Enter numbers only (for example ${unit.fromKg(240.0).toStringAsFixed(unit.decimals)}).',
    );
  }
  if (val <= 0) {
    return const ParsedWeightInput(error: 'Weight must be greater than zero.');
  }

  final kg = unit.toKg(val);
  if (kg < minKg) {
    return ParsedWeightInput(
      error:
          '${val.toStringAsFixed(unit.decimals)} ${unit.symbol} is only ${kg.toStringAsFixed(1)} kg (minimum cattle weight is ${minKg.toStringAsFixed(0)} kg).',
    );
  }
  if (kg > maxKg) {
    final unitHint = unit != WeightUnit.kg
        ? ' Check your unit — you are entering ${unit.fullName}, not kg.'
        : '';
    return ParsedWeightInput(
      error:
          '${val.toStringAsFixed(unit.decimals)} ${unit.symbol} equals ${kg.toStringAsFixed(0)} kg (max ${maxKg.toStringAsFixed(0)} kg).$unitHint',
    );
  }

  return ParsedWeightInput(weightKg: kg);
}

/// Reusable HCI-grade weight input with unit suffix badge, live kg conversion
/// preview, sanity guardrails, and keyboard-Done submission (never fails silently).
class ValidatedWeightField extends StatelessWidget {
  const ValidatedWeightField({
    super.key,
    required this.controller,
    required this.unit,
    required this.labelText,
    this.hintKg = 250.0,
    this.autofocus = false,
    this.allowEmpty = false,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final WeightUnit unit;
  final String labelText;
  final double hintKg;
  final bool autofocus;
  final bool allowEmpty;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final raw = value.text.trim();
        final preview = raw.isEmpty
            ? null
            : parseCattleWeightInput(raw, unit, allowEmpty: allowEmpty);

        String? helper;
        Color helperColor = c.tertiaryLabel;
        if (errorText == null) {
          if (preview != null && preview.error != null) {
            helper = preview.error;
            helperColor = c.amber;
          } else if (preview?.weightKg != null && unit != WeightUnit.kg) {
            helper =
                '= ${preview!.weightKg!.toStringAsFixed(1)} kg (${unit.conversionHint})';
            helperColor = c.accent;
          } else {
            final minU = unit.fromKg(15.0).toStringAsFixed(unit.decimals);
            final maxU = unit.fromKg(2000.0).toStringAsFixed(0);
            helper = 'Unit: ${unit.fullName} · Valid range $minU–$maxU ${unit.symbol}';
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autofocus: autofocus,
              textInputAction: TextInputAction.done,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: onChanged,
              onSubmitted: onSubmitted != null ? (_) => onSubmitted!() : null,
              decoration: InputDecoration(
                labelText: labelText,
                hintText:
                    'e.g. ${unit.fromKg(hintKg).toStringAsFixed(unit.decimals)}',
                errorText: errorText,
                errorMaxLines: 2,
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.accentSubtle,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          unit.symbol,
                          style: TextStyle(
                            color: c.accent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (helper != null) ...[
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  helper,
                  style: TextStyle(
                    color: helperColor,
                    fontSize: 12.2,
                    fontWeight: preview?.error != null || unit != WeightUnit.kg
                        ? FontWeight.w600
                        : FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

const List<String> _kWeightSources = [
  'Physical Scale',
  'Tape Formula',
  'Purchase / Manual',
];

/// Universal 1-step HCI dialog/sheet for logging OR editing a real cattle weight:
/// - Standalone without a photo (`existingRecord == null`) from My Herd or Animal Detail
/// - Attached to / editing an existing photo or manual record (`existingRecord != null`)
Future<MeasurementRecord?> showLogRealWeightDialog(
  BuildContext context, {
  int? preselectedAnimalId,
  MeasurementRecord? existingRecord,
  Future<Animal?> Function(BuildContext context)? onCreateNewAnimal,
  Future<void> Function(MeasurementRecord record)? onViewPhoto,
}) async {
  final state = context.read<AppState>();
  final unit = state.weightUnit;
  final isEdit = existingRecord != null;
  final isManualRecord = existingRecord?.isManual ?? true;

  final initialKg = isEdit
      ? (existingRecord.isManual
            ? existingRecord.effectiveKg
            : existingRecord.actualKg)
      : null;

  final weightCtrl = TextEditingController(
    text: initialKg != null
        ? unit.fromKg(initialKg).toStringAsFixed(unit.decimals)
        : '',
  );
  final noteCtrl = TextEditingController(text: existingRecord?.notes ?? '');

  var selectedDate = (existingRecord?.createdAt ?? DateTime.now()).toLocal();
  int? chosenAnimalId = isEdit ? existingRecord.animalId : preselectedAnimalId;
  String? selectedSource = (!isEdit) ? _kWeightSources.first : null;
  String? errorMsg;
  var saving = false;

  return showDialog<MeasurementRecord?>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setLocal) {
          final c = HigColors.of(ctx);
          final liveAnimals = ctx.watch<AppState>().animals;
          if (chosenAnimalId != null &&
              !liveAnimals.any((a) => a.id == chosenAnimalId)) {
            chosenAnimalId = null;
          }
          final dateLabel =
              '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

          Future<void> submit() async {
            if (saving) return;
            final allowClearOnPhoto = isEdit && !isManualRecord;
            final parsed = parseCattleWeightInput(
              weightCtrl.text,
              unit,
              allowEmpty: allowClearOnPhoto && existingRecord.actualKg != null,
            );
            if (!parsed.isValid) {
              setLocal(() => errorMsg = parsed.error);
              return;
            }

            setLocal(() {
              errorMsg = null;
              saving = true;
            });

            final rawNote = noteCtrl.text.trim();
            final combinedNote = (!isEdit && selectedSource != null)
                ? (rawNote.isEmpty ? selectedSource! : '$selectedSource · $rawNote')
                : rawNote;

            MeasurementRecord? saved;
            if (!isEdit) {
              saved = await state.addManualMeasurement(
                animalId: chosenAnimalId,
                weightKg: parsed.weightKg!,
                notes: combinedNote,
                recordedAt: selectedDate,
              );
            } else {
              final payload = <String, dynamic>{
                'animal_id': chosenAnimalId,
                'notes': combinedNote.isEmpty ? null : combinedNote,
                'recorded_at': selectedDate.toUtc().toIso8601String(),
                if (isManualRecord)
                  'weight_kg': parsed.weightKg
                else
                  'actual_kg': parsed.weightKg,
              };
              saved = await state.updateMeasurementRecord(
                measurementId: existingRecord.id,
                payload: payload,
              );
            }

            if (!ctx.mounted) return;
            if (saved != null) {
              if (!kIsWeb) HapticFeedback.mediumImpact();
              Navigator.pop(ctx, saved);
            } else {
              setLocal(() {
                saving = false;
                errorMsg = state.errorMessage ?? 'Could not save weight.';
              });
            }
          }

          return AlertDialog(
            backgroundColor: c.cardSolid,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    !isEdit
                        ? 'Log Real Weight'
                        : (isManualRecord
                              ? 'Edit Logged Weight'
                              : 'Log Real Weight for Photo'),
                    style: TextStyle(
                      color: c.label,
                      fontSize: 19.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                if (isEdit && !isManualRecord && onViewPhoto != null)
                  TextButton.icon(
                    onPressed: () => onViewPhoto(existingRecord),
                    icon: Icon(CupertinoIcons.photo, size: 15, color: c.accent),
                    label: const Text('Photo'),
                  ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isEdit && !isManualRecord) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceWell,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Photo AI Estimate: ${unit.formatKg(existingRecord.predictedKg)}  •  Logging the real weight updates this animal\'s official growth record.',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ] else if (!isEdit) ...[
                      Text(
                        'Record a weight you measured yourself (scale, chest tape, or purchase weight) — no photo needed.',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.5,
                          height: 1.42,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 1. Animal Ear Tag Selector (+ inline Create New!)
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int?>(
                            initialValue: chosenAnimalId,
                            dropdownColor: c.cardSolid,
                            decoration: const InputDecoration(
                              labelText: 'Cattle Ear Tag',
                              prefixIcon: Icon(CupertinoIcons.tag, size: 17),
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Unlinked (Quick Record)'),
                              ),
                              for (final a in liveAnimals)
                                DropdownMenuItem<int?>(
                                  value: a.id,
                                  child: Text(
                                    a.breed != null && a.breed!.isNotEmpty
                                        ? '${a.tag} (${a.breed})'
                                        : a.tag,
                                  ),
                                ),
                            ],
                            onChanged: (v) =>
                                setLocal(() => chosenAnimalId = v),
                          ),
                        ),
                        if (onCreateNewAnimal != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Create new ear tag',
                            style: IconButton.styleFrom(
                              backgroundColor: c.surfaceWell,
                            ),
                            onPressed: () async {
                              final created = await onCreateNewAnimal(ctx);
                              if (created != null) {
                                setLocal(() => chosenAnimalId = created.id);
                              }
                            },
                            icon: Icon(
                              CupertinoIcons.plus,
                              size: 18,
                              color: c.accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 2. Validated Weight Input
                    ValidatedWeightField(
                      controller: weightCtrl,
                      unit: unit,
                      autofocus: true,
                      allowEmpty:
                          isEdit &&
                          !isManualRecord &&
                          existingRecord.actualKg != null,
                      labelText: isEdit && !isManualRecord
                          ? 'Real Physical Weight (${unit.symbol})'
                          : 'Weight (${unit.symbol}) *',
                      errorText: errorMsg,
                      onChanged: (_) {
                        if (errorMsg != null) {
                          setLocal(() => errorMsg = null);
                        }
                      },
                      onSubmitted: submit,
                    ),
                    const SizedBox(height: 14),

                    // 3. Measurement Source Chips (for new manual logs)
                    if (!isEdit) ...[
                      Text(
                        'How was it measured?',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final src in _kWeightSources)
                            GestureDetector(
                              onTap: () => setLocal(() => selectedSource = src),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 130),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6.5,
                                ),
                                decoration: BoxDecoration(
                                  color: selectedSource == src
                                      ? c.accentSubtle
                                      : c.surfaceWell,
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: selectedSource == src
                                        ? c.accent
                                        : c.separator,
                                  ),
                                ),
                                child: Text(
                                  selectedSource == src ? '✓ $src' : src,
                                  style: TextStyle(
                                    color: selectedSource == src
                                        ? c.accent
                                        : c.secondaryLabel,
                                    fontSize: 12.4,
                                    fontWeight: selectedSource == src
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 4. Weighing Date Picker
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 1)),
                        );
                        if (picked != null) {
                          setLocal(() {
                            selectedDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              selectedDate.hour,
                              selectedDate.minute,
                            );
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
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
                                'Date: $dateLabel',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 13.8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'Change',
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 12.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. Optional Note
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Note (Optional)',
                        hintText: 'e.g. Morning weigh-in, Before feed',
                      ),
                    ),

                    if (isEdit) ...[
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: c.red,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                          onPressed: saving
                              ? null
                              : () async {
                                  final ok = await state.deleteMeasurementRecord(
                                    existingRecord.id,
                                  );
                                  if (ok && ctx.mounted) {
                                    Navigator.pop(ctx, existingRecord);
                                  }
                                },
                          icon: const Icon(CupertinoIcons.trash, size: 15),
                          label: const Text('Delete This Weighing Record'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx, null),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving ? null : submit,
                child: Text(saving ? 'Saving…' : 'Save Weight'),
              ),
            ],
          );
        },
      );
    },
  );
}
