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

/// Schaeffer's livestock tape-measure body-build presets (divisor in inches³ → lb).
enum TapeBodyBuild {
  standard('Standard Build', 300.0, 'Balanced beef or dairy frame (÷300)'),
  heavy('Heavy / Fat', 285.0, 'Deep, wide fattened barrel (+5%, ÷285)'),
  lean('Lean / Zebu', 315.0, 'Lighter frame or young stock (−5%, ÷315)');

  const TapeBodyBuild(this.label, this.divisor, this.caption);

  final String label;
  final double divisor;
  final String caption;
}

/// Computes live cattle weight (kg) from Heart Girth & Body Length using
/// Schaeffer's Formula: W_lb = (G_in² × L_in) / divisor, W_kg = W_lb / 2.20462.
/// Returns `null` if inputs are missing or outside realistic cattle tape bounds.
double? calculateSchaefferTapeWeightKg({
  required double heartGirth,
  required double bodyLength,
  bool inInches = false,
  TapeBodyBuild build = TapeBodyBuild.standard,
}) {
  if (heartGirth <= 0 || bodyLength <= 0) return null;
  final girthCm = inInches ? heartGirth * 2.54 : heartGirth;
  final lengthCm = inInches ? bodyLength * 2.54 : bodyLength;
  // Sanity bounds: calf (~55 cm) up to giant bull (~300 cm)
  if (girthCm < 50 || girthCm > 320 || lengthCm < 45 || lengthCm > 300) {
    return null;
  }
  final girthIn = girthCm / 2.54;
  final lengthIn = lengthCm / 2.54;
  final weightLb = (girthIn * girthIn * lengthIn) / build.divisor;
  final weightKg = weightLb / 2.20462262;
  if (weightKg < 15.0 || weightKg > 2000.0) return null;
  return weightKg;
}

/// Interactive Schaeffer Tape Measure Calculator widget reusable inside
/// `+ Log Real Weight` and inside the Field & Tape Guide screen.
class TapeFormulaCalculatorCard extends StatefulWidget {
  const TapeFormulaCalculatorCard({
    super.key,
    required this.unit,
    this.onCalculatedKg,
    this.compact = false,
  });

  final WeightUnit unit;
  final void Function(double weightKg, String dimensionSummary)? onCalculatedKg;
  final bool compact;

  @override
  State<TapeFormulaCalculatorCard> createState() =>
      _TapeFormulaCalculatorCardState();
}

class _TapeFormulaCalculatorCardState extends State<TapeFormulaCalculatorCard> {
  final _girthCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  bool _inInches = false;
  TapeBodyBuild _build = TapeBodyBuild.standard;
  double? _computedKg;

  @override
  void dispose() {
    _girthCtrl.dispose();
    _lengthCtrl.dispose();
    super.dispose();
  }

  void _recompute() {
    final g = double.tryParse(_girthCtrl.text.trim().replaceAll(',', '.'));
    final l = double.tryParse(_lengthCtrl.text.trim().replaceAll(',', '.'));
    final kg = (g != null && l != null)
        ? calculateSchaefferTapeWeightKg(
            heartGirth: g,
            bodyLength: l,
            inInches: _inInches,
            build: _build,
          )
        : null;
    setState(() => _computedKg = kg);
    if (kg != null && g != null && l != null) {
      final uStr = _inInches ? 'in' : 'cm';
      final summary =
          'Tape (${_build.label}): Girth ${g.toStringAsFixed(1)} $uStr × Length ${l.toStringAsFixed(1)} $uStr';
      widget.onCalculatedKg?.call(kg, summary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final dimUnit = _inInches ? 'in' : 'cm';
    final girthHint = _inInches ? 'e.g. 66.0' : 'e.g. 168';
    final lenHint = _inInches ? 'e.g. 57.0' : 'e.g. 145';

    return Container(
      padding: EdgeInsets.all(widget.compact ? 14 : 18),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.resize_h, size: 16, color: c.accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Chest Tape Calculator (Schaeffer\'s Formula)',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              CupertinoSlidingSegmentedControl<bool>(
                groupValue: _inInches,
                thumbColor: c.accent,
                backgroundColor: c.cardSolid,
                children: {
                  false: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      'cm',
                      style: TextStyle(
                        color: !_inInches ? Colors.white : c.label,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  true: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      'in',
                      style: TextStyle(
                        color: _inInches ? Colors.white : c.label,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                },
                onValueChanged: (v) {
                  if (v != null) {
                    setState(() => _inInches = v);
                    _recompute();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Wrap Heart Girth snug behind the front legs, and measure Body Length from point of shoulder to rear pin bone.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 12.3,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _girthCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => _recompute(),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: c.cardSolid,
                    labelText: 'Heart Girth ($dimUnit)',
                    hintText: girthHint,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lengthCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => _recompute(),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: c.cardSolid,
                    labelText: 'Body Length ($dimUnit)',
                    hintText: lenHint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final b in TapeBodyBuild.values)
                GestureDetector(
                  onTap: () {
                    setState(() => _build = b);
                    _recompute();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _build == b ? c.accentSubtle : c.cardSolid,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: _build == b ? c.accent : c.separator,
                      ),
                    ),
                    child: Text(
                      _build == b ? '✓ ${b.label}' : b.label,
                      style: TextStyle(
                        color: _build == b ? c.accent : c.secondaryLabel,
                        fontSize: 11.8,
                        fontWeight: _build == b
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_computedKg != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: c.accentSubtle,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.checkmark_seal_fill,
                    size: 16,
                    color: c.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tape Estimate: ${widget.unit.formatKg(_computedKg!)}${widget.unit != WeightUnit.kg ? ' (${_computedKg!.toStringAsFixed(1)} kg)' : ''}',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 13.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_girthCtrl.text.trim().isNotEmpty &&
              _lengthCtrl.text.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Check dimensions: expected cattle girth is ${_inInches ? "20–125 in" : "50–320 cm"} and length ${_inInches ? "18–118 in" : "45–300 cm"}.',
              style: TextStyle(
                color: c.amber,
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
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
  String? tapeDimensionNote;
  double? initialWeightKgOverride;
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
            final sourcePrefix = (!isEdit && selectedSource == 'Tape Formula' && tapeDimensionNote != null)
                ? tapeDimensionNote!
                : (!isEdit ? selectedSource : null);
            final combinedNote = sourcePrefix != null
                ? (rawNote.isEmpty ? sourcePrefix : '$sourcePrefix · $rawNote')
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
                      if (selectedSource == 'Tape Formula') ...[
                        const SizedBox(height: 12),
                        TapeFormulaCalculatorCard(
                          unit: unit,
                          compact: true,
                          onCalculatedKg: (kg, summary) {
                            tapeDimensionNote = summary;
                            initialWeightKgOverride = kg;
                            weightCtrl.text = unit
                                .fromKg(kg)
                                .toStringAsFixed(unit.decimals);
                            if (errorMsg != null) {
                              setLocal(() => errorMsg = null);
                            }
                          },
                        ),
                      ],
                      if (initialWeightKgOverride != null &&
                          selectedSource == 'Tape Formula')
                        const SizedBox(height: 4),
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
