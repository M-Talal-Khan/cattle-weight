import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'result_screen.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({
    super.key,
    this.preselectedAnimalId,
    this.onOpenStickerGuide,
  });

  final int? preselectedAnimalId;
  final VoidCallback? onOpenStickerGuide;

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final _picker = ImagePicker();
  int? _selectedAnimalId;
  QueueFilter _queueFilter = QueueFilter.all;

  @override
  void initState() {
    super.initState();
    _selectedAnimalId = widget.preselectedAnimalId;
  }

  @override
  void didUpdateWidget(covariant CaptureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.preselectedAnimalId != null &&
        widget.preselectedAnimalId != oldWidget.preselectedAnimalId) {
      setState(() => _selectedAnimalId = widget.preselectedAnimalId);
    }
  }

  Future<void> _openCalibrationModal() async {
    final state = context.read<AppState>();
    final validIds = state.animals.map((a) => a.id).toSet();
    int? tempAnimalId = validIds.contains(_selectedAnimalId)
        ? _selectedAnimalId
        : null;
    WeightUnit tempUnit = state.weightUnit;
    bool saveAsCustomPreset = true;
    bool saveAsPermanentDefault = false;
    final cmCtrl = TextEditingController(
      text: state.sessionStickerCm.toStringAsFixed(1),
    );

    final applied = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final parsedPreview = double.tryParse(cmCtrl.text.trim());
            final isCustomTyped =
                parsedPreview != null &&
                parsedPreview >= 2.0 &&
                parsedPreview <= 30.0 &&
                (parsedPreview - 20.0).abs() >= 0.05 &&
                (parsedPreview - 4.4).abs() >= 0.05;
            final currentSaved = context.watch<AppState>().savedCustomStickerSizes;

            return AlertDialog(
              title: const Text('Weighing Options'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Choose an ear tag, preferred weight unit, and sticker size for this session.',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.8,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      DropdownButtonFormField<int?>(
                        initialValue: tempAnimalId,
                        dropdownColor: c.cardSolid,
                        decoration: const InputDecoration(
                          labelText: 'Animal Ear Tag',
                          prefixIcon: Icon(CupertinoIcons.tag, size: 17),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Quick Weigh (Don’t link)'),
                          ),
                          ...state.animals.map(
                            (a) => DropdownMenuItem<int?>(
                              value: a.id,
                              child: Text(
                                a.breed != null && a.breed!.isNotEmpty
                                    ? '${a.tag} (${a.breed})'
                                    : a.tag,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) => setModalState(() => tempAnimalId = v),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<WeightUnit>(
                        initialValue: tempUnit,
                        dropdownColor: c.cardSolid,
                        decoration: const InputDecoration(
                          labelText: 'Weight Display Unit',
                          prefixIcon: Icon(CupertinoIcons.gauge, size: 17),
                        ),
                        items: WeightUnit.values
                            .map(
                              (u) => DropdownMenuItem<WeightUnit>(
                                value: u,
                                child: Text(u.fullName),
                              ),
                            )
                            .toList(),
                        onChanged: (u) {
                          if (u != null) setModalState(() => tempUnit = u);
                        },
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: cmCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setModalState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Session Sticker Diameter (2.0 – 30.0 cm)',
                          prefixIcon: Icon(CupertinoIcons.circle, size: 17),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _PresetChip(
                            label: '20.0 cm Field Sticker',
                            selected: cmCtrl.text.trim() == '20.0',
                            onTap: () =>
                                setModalState(() => cmCtrl.text = '20.0'),
                          ),
                          _PresetChip(
                            label: '4.4 cm Sample Photos',
                            selected: cmCtrl.text.trim() == '4.4',
                            onTap: () =>
                                setModalState(() => cmCtrl.text = '4.4'),
                          ),
                          for (final savedCm in currentSaved)
                            _PresetChip(
                              label: '${savedCm.toStringAsFixed(1)} cm (Saved)',
                              selected:
                                  cmCtrl.text.trim() ==
                                  savedCm.toStringAsFixed(1),
                              onTap: () => setModalState(
                                () => cmCtrl.text = savedCm.toStringAsFixed(1),
                              ),
                              onRemove: () =>
                                  state.removeCustomStickerSize(savedCm),
                            ),
                        ],
                      ),
                      if (isCustomTyped) ...[
                        const SizedBox(height: 12),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: saveAsCustomPreset,
                          onChanged: (v) => setModalState(
                            () => saveAsCustomPreset = v ?? true,
                          ),
                          title: Text(
                            'Save ${parsedPreview.toStringAsFixed(1)} cm as reusable quick preset',
                            style: TextStyle(color: c.label, fontSize: 13.5),
                          ),
                        ),
                      ],
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: saveAsPermanentDefault,
                        onChanged: (v) => setModalState(
                          () => saveAsPermanentDefault = v ?? false,
                        ),
                        title: Text(
                          'Remember as default even after restart',
                          style: TextStyle(color: c.secondaryLabel, fontSize: 13),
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
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );

    if (applied == true && mounted) {
      final parsed = double.tryParse(cmCtrl.text.trim());
      await state.setWeightUnit(tempUnit);
      if (parsed != null && parsed >= 2.0 && parsed <= 30.0) {
        if (saveAsCustomPreset) {
          await state.saveCustomStickerSize(
            parsed,
            applyToSession: true,
            saveAsDefault: saveAsPermanentDefault,
          );
        } else {
          state.setSessionStickerCm(parsed);
          if (saveAsPermanentDefault) {
            await state.saveSettings(
              serverUrl: state.serverUrl,
              stickerDiameterCm: parsed,
            );
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _selectedAnimalId = tempAnimalId;
      });
    }
  }

  Future<void> _promptCustomStickerCmForItem(WeighQueueItem item) async {
    final state = context.read<AppState>();
    final ctrl = TextEditingController(text: item.stickerCm.toStringAsFixed(1));
    bool saveForReuse = true;
    bool applyToSession = true;
    bool applyToWaitingQueue = false;
    final unconfirmedCount = state.weighQueue
        .where(
          (i) =>
              i.stage == QueueStage.awaitingApproval ||
              i.stage == QueueStage.failed,
        )
        .length;

    final result = await showDialog<({
      double cm,
      bool saveForReuse,
      bool applyToSession,
      bool applyToWaitingQueue,
    })>(
      context: context,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final savedList = context.watch<AppState>().savedCustomStickerSizes;
            return AlertDialog(
              title: const Text('Custom Sticker Size'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Updates ${item.filename} right away — no need to re-upload the photo.',
                        style: TextStyle(color: c.secondaryLabel, fontSize: 13.5),
                      ),
                      if (savedList.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Saved custom sizes (tap to fill):',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 12.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final savedCm in savedList)
                              _PresetChip(
                                label: '${savedCm.toStringAsFixed(1)} cm',
                                selected:
                                    ctrl.text.trim() ==
                                    savedCm.toStringAsFixed(1),
                                onTap: () => setModalState(
                                  () => ctrl.text = savedCm.toStringAsFixed(1),
                                ),
                                onRemove: () =>
                                    state.removeCustomStickerSize(savedCm),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextField(
                        controller: ctrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setModalState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Sticker Diameter (2.0 – 30.0 cm)',
                          prefixIcon: Icon(CupertinoIcons.circle, size: 17),
                        ),
                      ),
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: saveForReuse,
                        onChanged: (v) =>
                            setModalState(() => saveForReuse = v ?? true),
                        title: Text(
                          'Save custom size for quick reuse',
                          style: TextStyle(color: c.label, fontSize: 13.5),
                        ),
                      ),
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: applyToSession,
                        onChanged: (v) =>
                            setModalState(() => applyToSession = v ?? true),
                        title: Text(
                          'Keep using this size for new photos in this session',
                          style: TextStyle(color: c.label, fontSize: 13.5),
                        ),
                      ),
                      if (unconfirmedCount > 1)
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: applyToWaitingQueue,
                          onChanged: (v) => setModalState(
                            () => applyToWaitingQueue = v ?? false,
                          ),
                          title: Text(
                            'Reapply to all $unconfirmedCount unconfirmed photos in queue',
                            style: TextStyle(color: c.label, fontSize: 13.5),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final val = double.tryParse(ctrl.text.trim());
                    if (val != null && val >= 2.0 && val <= 30.0) {
                      Navigator.pop(ctx, (
                        cm: val,
                        saveForReuse: saveForReuse,
                        applyToSession: applyToSession,
                        applyToWaitingQueue: applyToWaitingQueue,
                      ));
                    }
                  },
                  child: const Text('Apply Size'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null && mounted) {
      if (result.saveForReuse) {
        await state.saveCustomStickerSize(
          result.cm,
          applyToSession: result.applyToSession,
        );
      } else if (result.applyToSession) {
        state.setSessionStickerCm(result.cm);
      }
      if (result.applyToWaitingQueue) {
        await state.reapplyStickerSizeToUnconfirmed(result.cm);
      } else {
        await state.updateQueueItemStickerCm(item.id, result.cm);
      }
    }
  }

  Future<void> _pickMultiFiles() async {
    final state = context.read<AppState>();
    state.clearError();
    try {
      final files = await _picker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (files.isEmpty) return;
      for (final f in files) {
        final bytes = await f.readAsBytes();
        state.enqueueCow(
          imageBytes: bytes,
          filename: f.name.isNotEmpty ? f.name : 'cattle.jpg',
          stickerCm: state.sessionStickerCm,
          animalId: _selectedAnimalId,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load photos: $e')),
      );
    }
  }

  Future<void> _pickCamera() async {
    final state = context.read<AppState>();
    state.clearError();
    try {
      final f = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      state.enqueueCow(
        imageBytes: bytes,
        filename: f.name.isNotEmpty ? f.name : 'camera_cow.jpg',
        stickerCm: state.sessionStickerCm,
        animalId: _selectedAnimalId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera unavailable: $e')),
      );
    }
  }

  Widget _decodeB64Image(String b64, {double? height}) {
    try {
      final bytes = base64Decode(b64);
      return Image.memory(
        bytes,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  bool _matchesFilter(WeighQueueItem item, QueueFilter filter) {
    return switch (filter) {
      QueueFilter.all => true,
      QueueFilter.needsCheck => item.stage == QueueStage.awaitingApproval,
      QueueFilter.inProgress =>
        item.stage == QueueStage.detectingSticker ||
            item.stage == QueueStage.queuedForEstimation ||
            item.stage == QueueStage.estimatingWeight,
      QueueFilter.done =>
        item.stage == QueueStage.completed || item.stage == QueueStage.failed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final unit = state.weightUnit;
    final validAnimalIds = state.animals.map((a) => a.id).toSet();
    final safeAnimalId = validAnimalIds.contains(_selectedAnimalId)
        ? _selectedAnimalId
        : null;
    final linkedTag = safeAnimalId != null
        ? state.animals.firstWhere((a) => a.id == safeAnimalId).tag
        : 'Quick Weigh';

    final activeItem = state.activeQueueItem;
    final viewportW = MediaQuery.sizeOf(context).width;
    final horizontalPad = (viewportW * 0.035).clamp(18.0, 42.0);

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontalPad, 34, horizontalPad, 64),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1340),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: HigPageHeader(
                    eyebrow: 'Photo Scale',
                    title: 'Weigh Cattle',
                    subtitle:
                        'Upload one or multiple side photos, confirm the round sticker, and view weights in ${unit.fullName.toLowerCase()}.',
                    trailing: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        if (activeItem != null)
                          HigButton(
                            label: 'Upload More Photos',
                            icon: CupertinoIcons.plus,
                            secondary: true,
                            expand: false,
                            onPressed: () => state.selectQueueItem(null),
                          ),
                        HigButton(
                          label: 'Options (${unit.symbol})',
                          icon: CupertinoIcons.slider_horizontal_3,
                          secondary: true,
                          expand: false,
                          onPressed: _openCalibrationModal,
                        ),
                      ],
                    ),
                  ),
                ),

                // Top Row — 4 Friendly Summary Cards
                FadeSlideIn(
                  delayMs: 40,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 760;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.scope,
                          tint: c.amber,
                          label: 'Ready to Check',
                          value: '${state.queueAwaitingApprovalCount}',
                          caption: 'Confirm sticker ring',
                          onTap: () => setState(
                            () => _queueFilter = QueueFilter.needsCheck,
                          ),
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.checkmark_circle_fill,
                          tint: c.accent,
                          label: 'Working / Done',
                          value:
                              '${state.queueProcessingCount} / ${state.queueCompletedCount}',
                          caption: 'Calculates automatically',
                          onTap: () =>
                              setState(() => _queueFilter = QueueFilter.all),
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.circle_grid_hex,
                          tint: c.amber,
                          label: 'Session Sticker',
                          value: state.sessionStickerCm.toStringAsFixed(1),
                          unit: 'cm',
                          caption: 'Tap to change or save size',
                          onTap: _openCalibrationModal,
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.gauge,
                          tint: c.indigo,
                          label: 'Unit & Animal',
                          value: unit.symbol,
                          caption: linkedTag,
                          onTap: _openCalibrationModal,
                        ),
                      ];
                      if (wide) {
                        return Row(
                          children: [
                            for (var i = 0; i < cards.length; i++) ...[
                              Expanded(child: cards[i]),
                              if (i < cards.length - 1)
                                const SizedBox(width: 18),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: cards[0]),
                              const SizedBox(width: 14),
                              Expanded(child: cards[1]),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(child: cards[2]),
                              const SizedBox(width: 14),
                              Expanded(child: cards[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Sample Cattle Strip (50 Ready-to-Try Photos)
                if (state.sampleImages.isNotEmpty) ...[
                  FadeSlideIn(
                    delayMs: 70,
                    child: BentoTile(
                      eyebrow:
                          'Try Sample Cattle (${state.sampleImages.length} photos ready)',
                      title: 'Tap Any Animal Below to Test',
                      subtitle:
                          'Click a few sample cows in a row to add them to your Photo Queue and try instant sticker checking.',
                      padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                      child: SizedBox(
                        height: 78,
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(
                            dragDevices: {
                              PointerDeviceKind.touch,
                              PointerDeviceKind.mouse,
                              PointerDeviceKind.trackpad,
                            },
                          ),
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: state.sampleImages.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (_, idx) {
                              final sample = state.sampleImages[idx];
                              return _SampleCowCard(
                                item: sample,
                                unit: unit,
                                imageUrl:
                                    '${state.serverUrl}/api/v1/samples/${sample.filename}',
                                onTap: () => state.enqueueSampleCow(
                                  sample: sample,
                                  animalId: safeAnimalId,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (state.errorMessage != null) ...[
                  HigBanner(message: state.errorMessage!),
                  const SizedBox(height: 18),
                ],

                // 8-col Active Photo Stage + 4-col Filterable Photo Queue
                FadeSlideIn(
                  delayMs: 110,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final stageWidget = _buildActiveStageTile(
                        context,
                        c,
                        state,
                        unit,
                        activeItem,
                      );
                      final queueRail = _buildQueueRailTile(
                        context,
                        c,
                        state,
                        unit,
                      );

                      if (!wide) {
                        return Column(
                          children: [
                            stageWidget,
                            const SizedBox(height: 22),
                            queueRail,
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 8, child: stageWidget),
                          const SizedBox(width: 24),
                          Expanded(flex: 4, child: queueRail),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveStageTile(
    BuildContext context,
    HigColors c,
    AppState state,
    WeightUnit unit,
    WeighQueueItem? item,
  ) {
    // 1. Upload / Add-Photos Tile
    if (item == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BentoTile(
            eyebrow: 'Add Photos',
            title: 'Upload Cattle Side Photos',
            subtitle:
                'Choose one or several photos at once. Active session sticker size is ${state.sessionStickerCm.toStringAsFixed(1)} cm — change or save a custom size anytime without re-uploading.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: _pickMultiFiles,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      height: 248,
                      decoration: BoxDecoration(
                        color: c.surfaceWell,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: c.cardSolid,
                                  shape: BoxShape.circle,
                                  boxShadow: c.cardShadow,
                                ),
                                child: Icon(
                                  CupertinoIcons.photo_on_rectangle,
                                  size: 24,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                kIsWeb
                                    ? 'Click to select one or multiple cattle photos'
                                    : 'Choose photos from Gallery or snap with Camera',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'KiloMoo automatically finds the animal and highlights the round sticker in ~0.4 seconds.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: HigButton(
                        label: 'Choose Photos',
                        icon: CupertinoIcons.folder,
                        onPressed: _pickMultiFiles,
                      ),
                    ),
                    const SizedBox(width: 12),
                    HigButton(
                      label: 'Camera',
                      icon: CupertinoIcons.camera,
                      secondary: true,
                      expand: false,
                      onPressed: _pickCamera,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          BentoTile(
            eyebrow: 'Before You Snap',
            title: 'Photo & Sticker Guidelines for Clean Detection',
            trailing: widget.onOpenStickerGuide != null
                ? TextButton(
                    onPressed: widget.onOpenStickerGuide,
                    child: Text(
                      'Full Sticker Guide →',
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
            child: LayoutBuilder(
              builder: (ctx, cns) {
                final twoCol = cns.maxWidth >= 560;
                const tips = [
                  _QuickGuideItem(
                    icon: CupertinoIcons.cloud_sun_fill,
                    title: 'Stand in Full Open Shade',
                    detail:
                        'Keep the animal in complete shade without direct sunlight, which washes out the yellow marker and disrupts sticker detection.',
                  ),
                  _QuickGuideItem(
                    icon: CupertinoIcons.moon_stars_fill,
                    title: 'Avoid Night Flash Shadows',
                    detail:
                        'Night photos with camera flash cast dark cattle shadows on walls or ground that bleed into the animal silhouette.',
                  ),
                  _QuickGuideItem(
                    icon: CupertinoIcons.circle_fill,
                    title: 'Use Matte Rigid Yellow Disc',
                    detail:
                        'Use non-reflective matte yellow cardstock cut cleanly on stiff board so flash or sunlight glare does not blur the circle edge.',
                  ),
                  _QuickGuideItem(
                    icon: CupertinoIcons.person_crop_rectangle,
                    title: 'Clean Contrasting Wall & No Herd Behind',
                    detail:
                        'Ensure zero other cattle appear in the background and shoot against a plain, contrasting solid wall whenever possible.',
                  ),
                ];
                if (!twoCol) {
                  return Column(
                    children: [
                      for (var i = 0; i < tips.length; i++) ...[
                        tips[i],
                        if (i < tips.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tips[0]),
                          const SizedBox(width: 12),
                          Expanded(child: tips[1]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tips[2]),
                          const SizedBox(width: 12),
                          Expanded(child: tips[3]),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      );
    }

    // 2. Finding Sticker (~0.4s)
    if (item.stage == QueueStage.detectingSticker) {
      return BentoTile(
        eyebrow: 'Step 1 of 2  •  Finding Sticker',
        title: item.filename,
        subtitle:
            'Outlining the animal and locating the ${item.stickerCm.toStringAsFixed(1)} cm round sticker...',
        trailing: const CupertinoActivityIndicator(radius: 11),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                item.imageBytes,
                height: 280,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 16),
            _ResponsiveActionButtons(
              primary: HigButton(
                label: 'Add More Photos',
                icon: CupertinoIcons.plus,
                secondary: true,
                expand: true,
                onPressed: () => state.selectQueueItem(null),
              ),
              secondary: HigButton(
                label: 'Cancel',
                icon: CupertinoIcons.xmark,
                secondary: true,
                destructive: true,
                expand: true,
                onPressed: () => state.cancelQueueItem(item.id),
              ),
            ),
          ],
        ),
      );
    }

    // 3. Confirm Sticker Ring
    if (item.stage == QueueStage.awaitingApproval &&
        item.stickerPreview != null) {
      final prev = item.stickerPreview!;
      final st = prev.sticker;
      return BentoTile(
        eyebrow: 'Step 2 of 2  •  Confirm Sticker',
        title: 'Does the circle match your sticker? (${item.filename})',
        subtitle:
            'Check the highlighted ring below. Picked the wrong sticker size earlier? Tap a size button below to update right away without re-uploading.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InlineItemStickerCmBar(
              currentCm: item.stickerCm,
              savedCustomSizes: state.savedCustomStickerSizes,
              onSelectPreset: (cm) {
                state.setSessionStickerCm(cm);
                state.updateQueueItemStickerCm(item.id, cm);
              },
              onRemoveCustom: state.removeCustomStickerSize,
              onOpenCustom: () => _promptCustomStickerCmForItem(item),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (ctx, cns) {
                final sideBySide = cns.maxWidth >= 560;
                final fullPreview = ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _decodeB64Image(prev.previewPngBase64, height: 270),
                );
                final zoomBox = Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _decodeB64Image(prev.zoomPngBase64, height: 170),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Close-Up Check',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.stickerCm.toStringAsFixed(1)} cm sticker  •  ${st.diameterPx.toStringAsFixed(0)} px wide',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
                if (!sideBySide) {
                  return Column(
                    children: [
                      fullPreview,
                      const SizedBox(height: 14),
                      zoomBox,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 3, child: fullPreview),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: zoomBox),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            _ResponsiveActionButtons(
              primaryFlex: 2,
              primary: HigButton(
                label: state.queueAwaitingApprovalCount > 1
                    ? 'Confirm & Check Next (${state.queueAwaitingApprovalCount - 1} more)'
                    : 'Confirm & Calculate Weight',
                icon: CupertinoIcons.checkmark_alt,
                expand: true,
                onPressed: () => state.approveQueueItem(item.id),
              ),
              secondary: HigButton(
                label: 'Remove',
                icon: CupertinoIcons.trash,
                secondary: true,
                destructive: true,
                expand: true,
                onPressed: () => state.removeQueueItem(item.id),
              ),
            ),
          ],
        ),
      );
    }

    // 4A. Waiting in line
    if (item.stage == QueueStage.queuedForEstimation) {
      return BentoTile(
        eyebrow: 'In Line',
        title: '${item.filename} is Up Next',
        subtitle:
            'Sticker confirmed (${item.stickerCm.toStringAsFixed(1)} cm). KiloMoo processes photos one after another so every weight finishes reliably.',
        trailing: MonoTag(
          text: 'Waiting in line',
          tint: c.accent,
          dotColor: c.accent,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.stickerPreview != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _decodeB64Image(
                  item.stickerPreview!.previewPngBase64,
                  height: 240,
                ),
              ),
            const SizedBox(height: 16),
            _ResponsiveActionButtons(
              primaryFlex: 2,
              primary: HigButton(
                label: 'Upload or Check More Cattle',
                icon: CupertinoIcons.plus,
                expand: true,
                onPressed: () => state.selectQueueItem(null),
              ),
              secondary: HigButton(
                label: 'Cancel',
                icon: CupertinoIcons.xmark,
                secondary: true,
                destructive: true,
                expand: true,
                onPressed: () => state.cancelQueueItem(item.id),
              ),
            ),
          ],
        ),
      );
    }

    // 4B. Actively Calculating Weight
    if (item.stage == QueueStage.estimatingWeight) {
      return BentoTile(
        eyebrow: 'Calculating Weight',
        title: 'Measuring ${item.filename}...',
        subtitle:
            'Measuring body proportions and 3D shape in the background. You don’t need to wait here — feel free to add or check other photos!',
        trailing: const CupertinoActivityIndicator(radius: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.stickerPreview != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _decodeB64Image(
                  item.stickerPreview!.previewPngBase64,
                  height: 250,
                ),
              ),
            const SizedBox(height: 16),
            _ResponsiveActionButtons(
              primaryFlex: 2,
              primary: HigButton(
                label: 'Add or Check Another Photo',
                icon: CupertinoIcons.plus,
                expand: true,
                onPressed: () => state.selectQueueItem(null),
              ),
              secondary: HigButton(
                label: 'Cancel Prediction',
                icon: CupertinoIcons.xmark_circle,
                secondary: true,
                destructive: true,
                expand: true,
                onPressed: () => state.cancelQueueItem(item.id),
              ),
            ),
          ],
        ),
      );
    }

    // 5. Completed Item (Displays in Preferred Unit!)
    if (item.stage == QueueStage.completed && item.result != null) {
      final res = item.result!;
      final formattedPred = unit.formatKg(res.weightKg);
      final kgNote = unit != WeightUnit.kg
          ? ' (${res.weightKg.toStringAsFixed(1)} kg)'
          : '';
      final deltaKg = item.knownActualKg != null
          ? (res.weightKg - item.knownActualKg!).abs()
          : null;

      return BentoTile(
        eyebrow: 'Weight Ready',
        title: '$formattedPred$kgNote  —  ${item.filename}',
        subtitle: item.knownActualKg != null
            ? 'Actual Scale Weight: ${unit.formatKg(item.knownActualKg!)}  •  Difference: ±${unit.formatKg(deltaKg!)}'
            : 'Measured with ${item.stickerCm.toStringAsFixed(1)} cm sticker',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InlineItemStickerCmBar(
              currentCm: item.stickerCm,
              savedCustomSizes: state.savedCustomStickerSizes,
              completedMode: true,
              onSelectPreset: (cm) {
                state.setSessionStickerCm(cm);
                state.updateQueueItemStickerCm(item.id, cm);
              },
              onRemoveCustom: state.removeCustomStickerSize,
              onOpenCustom: () => _promptCustomStickerCmForItem(item),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: _decodeB64Image(res.overlayPngBase64, height: 280),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: HigButton(
                    label: 'View Full Result & Details',
                    icon: CupertinoIcons.arrow_up_right_square,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ResultScreen(
                            result: res,
                            originalBytes: item.imageBytes,
                            initialActualKg: item.knownActualKg,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                HigButton(
                  label: 'Weigh Another',
                  icon: CupertinoIcons.plus,
                  secondary: true,
                  expand: false,
                  onPressed: () => state.selectQueueItem(null),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // 6. Needs Retry
    return BentoTile(
      eyebrow: 'Needs Attention',
      title: item.filename,
      subtitle: item.errorMessage ?? 'Could not read this photo.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InlineItemStickerCmBar(
            currentCm: item.stickerCm,
            savedCustomSizes: state.savedCustomStickerSizes,
            onSelectPreset: (cm) {
              state.setSessionStickerCm(cm);
              state.updateQueueItemStickerCm(item.id, cm);
            },
            onRemoveCustom: state.removeCustomStickerSize,
            onOpenCustom: () => _promptCustomStickerCmForItem(item),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: HigButton(
                  label: 'Try Again',
                  icon: CupertinoIcons.refresh,
                  onPressed: () => state.retryQueueItem(item.id),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HigButton(
                  label: 'Remove',
                  secondary: true,
                  destructive: true,
                  onPressed: () => state.removeQueueItem(item.id),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQueueRailTile(
    BuildContext context,
    HigColors c,
    AppState state,
    WeightUnit unit,
  ) {
    final allItems = state.weighQueue;
    final filtered = allItems
        .where((i) => _matchesFilter(i, _queueFilter))
        .toList();

    return BentoTile(
      eyebrow: 'Your Uploads',
      title: 'Photo Queue (${allItems.length})',
      trailing: state.queueCompletedCount > 0
          ? TextButton(
              onPressed: state.clearCompletedQueue,
              child: Text(
                'Clear Done',
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Interactive Queue Filter Tabs!
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _FilterChipButton(
                label: 'All (${allItems.length})',
                active: _queueFilter == QueueFilter.all,
                onTap: () => setState(() => _queueFilter = QueueFilter.all),
              ),
              _FilterChipButton(
                label: 'Needs Check (${state.queueAwaitingApprovalCount})',
                active: _queueFilter == QueueFilter.needsCheck,
                onTap: () =>
                    setState(() => _queueFilter = QueueFilter.needsCheck),
              ),
              _FilterChipButton(
                label: 'Working (${state.queueProcessingCount})',
                active: _queueFilter == QueueFilter.inProgress,
                onTap: () =>
                    setState(() => _queueFilter = QueueFilter.inProgress),
              ),
              _FilterChipButton(
                label: 'Done (${state.queueCompletedCount})',
                active: _queueFilter == QueueFilter.done,
                onTap: () => setState(() => _queueFilter = QueueFilter.done),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (allItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  Icon(
                    CupertinoIcons.photo_on_rectangle,
                    size: 30,
                    color: c.tertiaryLabel,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No photos in queue yet.\nTap a sample animal above or upload your own photos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No photos in this filter right now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.secondaryLabel, fontSize: 14),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 450),
              child: Scrollbar(
                thumbVisibility: filtered.length > 5,
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(right: 6),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _QueueItemCard(
                    item: filtered[i],
                    unit: unit,
                    selected: state.activeQueueItemId == filtered[i].id,
                    onTap: () => state.selectQueueItem(filtered[i].id),
                    onRemove: () => state.removeQueueItem(filtered[i].id),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: active ? c.accent : c.surfaceWell,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : c.secondaryLabel,
              fontSize: 12.2,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineItemStickerCmBar extends StatelessWidget {
  const _InlineItemStickerCmBar({
    required this.currentCm,
    required this.savedCustomSizes,
    required this.onSelectPreset,
    required this.onRemoveCustom,
    required this.onOpenCustom,
    this.completedMode = false,
  });

  final double currentCm;
  final List<double> savedCustomSizes;
  final ValueChanged<double> onSelectPreset;
  final ValueChanged<double> onRemoveCustom;
  final VoidCallback onOpenCustom;
  final bool completedMode;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final is44 = (currentCm - 4.4).abs() < 0.05;
    final is200 = (currentCm - 20.0).abs() < 0.05;
    final matchesSaved = savedCustomSizes.any(
      (s) => (s - currentCm).abs() < 0.05,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.circle_grid_hex, size: 17, color: c.amber),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  completedMode
                      ? 'Sticker size: ${currentCm.toStringAsFixed(1)} cm (tap to recalculate)'
                      : 'Sticker size for this photo: ${currentCm.toStringAsFixed(1)} cm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MiniCmChip(
                label: '4.4 cm',
                active: is44,
                onTap: () => onSelectPreset(4.4),
              ),
              _MiniCmChip(
                label: '20.0 cm',
                active: is200,
                onTap: () => onSelectPreset(20.0),
              ),
              for (final customCm in savedCustomSizes)
                _MiniCmChip(
                  label: '${customCm.toStringAsFixed(1)} cm',
                  active: (currentCm - customCm).abs() < 0.05,
                  onTap: () => onSelectPreset(customCm),
                  onRemove: () => onRemoveCustom(customCm),
                ),
              _MiniCmChip(
                label: (!is44 && !is200 && !matchesSaved)
                    ? '${currentCm.toStringAsFixed(1)} cm ✎'
                    : 'Other size…',
                active: !is44 && !is200 && !matchesSaved,
                onTap: onOpenCustom,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniCmChip extends StatelessWidget {
  const _MiniCmChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.onRemove,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: EdgeInsets.fromLTRB(12, 6.5, onRemove != null ? 8 : 12, 6.5),
          decoration: BoxDecoration(
            color: active ? c.accent : c.cardSolid,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : c.label,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onRemove,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 14,
                    color: active ? Colors.white70 : c.tertiaryLabel,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueItemCard extends StatelessWidget {
  const _QueueItemCard({
    required this.item,
    required this.unit,
    required this.selected,
    required this.onTap,
    required this.onRemove,
  });

  final WeighQueueItem item;
  final WeightUnit unit;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final (String statusText, Color badgeColor, bool spinning) =
        switch (item.stage) {
          QueueStage.detectingSticker => (
            'Finding sticker…',
            c.secondaryLabel,
            true,
          ),
          QueueStage.awaitingApproval => ('Tap to Check', c.amber, false),
          QueueStage.queuedForEstimation => (
            'Waiting in line',
            c.accent,
            false,
          ),
          QueueStage.estimatingWeight => (
            'Calculating weight…',
            c.accent,
            true,
          ),
          QueueStage.completed => (
            item.result != null
                ? '${unit.formatKg(item.result!.weightKg)} ✓'
                : 'Done ✓',
            c.label,
            false,
          ),
          QueueStage.failed => ('Needs retry', c.red, false),
        };

    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: selected ? c.accentSubtle : c.surfaceWell,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.memory(
                  item.imageBytes,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.label,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (spinning) ...[
                          const CupertinoActivityIndicator(radius: 6),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            '$statusText  •  ${item.stickerCm.toStringAsFixed(1)} cm',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  CupertinoIcons.xmark,
                  size: 14,
                  color: c.tertiaryLabel,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SampleCowCard extends StatefulWidget {
  const _SampleCowCard({
    required this.item,
    required this.unit,
    required this.imageUrl,
    this.onTap,
  });

  final SampleImageItem item;
  final WeightUnit unit;
  final String imageUrl;
  final VoidCallback? onTap;

  @override
  State<_SampleCowCard> createState() => _SampleCowCardState();
}

class _SampleCowCardState extends State<_SampleCowCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final displayTitle = widget.item.actualKg != null
        ? '${widget.item.filename.split('_').first}  •  ${widget.unit.formatKg(widget.item.actualKg!)}'
        : widget.item.label;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 224,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: _hovered ? c.cardElevated : c.surfaceWell,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.network(
                  widget.imageUrl,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 54,
                    height: 54,
                    color: c.cardSolid,
                    child: Icon(
                      CupertinoIcons.photo,
                      color: c.secondaryLabel,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.label,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+ Add to queue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickGuideItem extends StatelessWidget {
  const _QuickGuideItem({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: c.cardSolid,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: c.accent),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 12.6,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onRemove,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(13, 8, onRemove != null ? 9 : 13, 8),
          decoration: BoxDecoration(
            color: selected ? c.accent : c.surfaceWell,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : c.label,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onRemove,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 14,
                    color: selected ? Colors.white70 : c.tertiaryLabel,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ResponsiveActionButtons extends StatelessWidget {
  const _ResponsiveActionButtons({
    required this.primary,
    required this.secondary,
    this.primaryFlex = 1,
  });

  final Widget primary;
  final Widget secondary;
  final int primaryFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primary,
              const SizedBox(height: 10),
              secondary,
            ],
          );
        }
        return Row(
          children: [
            Expanded(flex: primaryFlex, child: primary),
            const SizedBox(width: 12),
            Expanded(child: secondary),
          ],
        );
      },
    );
  }
}
