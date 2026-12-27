import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import '../widgets/manual_sticker_editor.dart';
import '../widgets/weight_dialogs.dart';
import 'animal_detail_screen.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppState>().ensureSamplesLoaded();
      }
    });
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
            final currentSaved =
                context.watch<AppState>().savedCustomStickerSizes;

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
                        'Set default ear tag, preferred weight unit, and reference sticker diameter for new photos.',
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
                          labelText: 'Default Animal Ear Tag',
                          prefixIcon: Icon(CupertinoIcons.tag, size: 17),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Quick Weigh (Unlinked)'),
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
                        onChanged: (v) =>
                            setModalState(() => tempAnimalId = v),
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
                            label: '20.0 cm · Field Sticker',
                            selected: cmCtrl.text.trim() == '20.0',
                            onTap: () =>
                                setModalState(() => cmCtrl.text = '20.0'),
                          ),
                          _PresetChip(
                            label: '4.4 cm · Sample Photos',
                            selected: cmCtrl.text.trim() == '4.4',
                            onTap: () =>
                                setModalState(() => cmCtrl.text = '4.4'),
                          ),
                          for (final savedCm in currentSaved)
                            _PresetChip(
                              label:
                                  '${savedCm.toStringAsFixed(1)} cm · Saved',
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
                            'Save ${parsedPreview.toStringAsFixed(1)} cm as reusable preset',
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
                          'Remember as default after restart',
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13,
                          ),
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
    final ctrl =
        TextEditingController(text: item.stickerCm.toStringAsFixed(1));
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
            final savedList =
                context.watch<AppState>().savedCustomStickerSizes;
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
                        'Updates ${item.filename} in memory without re-uploading.',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.5,
                        ),
                      ),
                      if (savedList.isNotEmpty) ...[
                        const SizedBox(height: 12),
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
                          'Use for new photos in this session',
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
                            'Reapply to all $unconfirmedCount unconfirmed photos',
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

  void _openPhotoTipsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return Container(
          constraints: const BoxConstraints(maxWidth: 640),
          decoration: BoxDecoration(
            color: c.cardSolid,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: SafeArea(
            top: false,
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
                        child: Text(
                          'Photo & Sticker Checklist',
                          style: TextStyle(
                            color: c.label,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      if (widget.onOpenStickerGuide != null)
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            widget.onOpenStickerGuide!();
                          },
                          child: Text(
                            'Full Guide →',
                            style: TextStyle(
                              color: c.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _QuickGuideItem(
                    icon: CupertinoIcons.cloud_sun_fill,
                    title: 'Stand in Full Open Shade',
                    detail:
                        'Avoid harsh direct sunlight that washes out the yellow sticker edge.',
                  ),
                  const SizedBox(height: 10),
                  const _QuickGuideItem(
                    icon: CupertinoIcons.moon_stars_fill,
                    title: 'Avoid Night Flash Shadows',
                    detail:
                        'Night flash casts dark wall/ground shadows that merge into the cow outline.',
                  ),
                  const SizedBox(height: 10),
                  const _QuickGuideItem(
                    icon: CupertinoIcons.circle_fill,
                    title: 'Use Matte Rigid 20 cm Yellow Disc',
                    detail:
                        'Mount matte yellow paper onto stiff card/foam board so it never bends on the ribcage.',
                  ),
                  const SizedBox(height: 10),
                  const _QuickGuideItem(
                    icon: CupertinoIcons.person_crop_rectangle,
                    title: 'Plain Background & One Cow Only',
                    detail:
                        'Stand 3–5 m straight to the side with no other cattle overlapping behind.',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openSampleCattleSheet(int? safeAnimalId) {
    context.read<AppState>().ensureSamplesLoaded();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollCtrl) {
            final liveState = ctx.watch<AppState>();
            final unit = liveState.weightUnit;
            final queuedNames = liveState.weighQueue
                .map((q) => q.filename)
                .toSet();

            return Container(
              decoration: BoxDecoration(
                color: c.cardSolid,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: SafeArea(
                top: false,
                child: Column(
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sample Cattle (${liveState.sampleImages.length})',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Uses 4.4 cm dataset sticker automatically. Tap multiple cows to test queue reordering.',
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 12.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        HigButton(
                          label: 'Done (${liveState.weighQueue.length})',
                          height: 38,
                          expand: false,
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: GridView.builder(
                        controller: scrollCtrl,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 260,
                              mainAxisExtent: 74,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                        itemCount: liveState.sampleImages.length,
                        itemBuilder: (_, idx) {
                          final sample = liveState.sampleImages[idx];
                          final alreadyQueued = queuedNames.contains(
                            sample.filename,
                          );
                          return _SampleCowCard(
                            item: sample,
                            unit: unit,
                            alreadyQueued: alreadyQueued,
                            imageUrl:
                                '${liveState.serverUrl}/api/v1/samples/${sample.filename}',
                            onTap: () => liveState.enqueueSampleCow(
                              sample: sample,
                              animalId: safeAnimalId,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

    final viewportW = MediaQuery.sizeOf(context).width;
    final isMobile = viewportW < 600;
    final horizontalPad = isMobile
        ? 16.0
        : (viewportW * 0.035).clamp(18.0, 42.0);

    final orderedItems = state.orderedWeighQueue;
    final filteredItems = orderedItems
        .where((i) => _matchesFilter(i, _queueFilter))
        .toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        isMobile ? 16 : 30,
        horizontalPad,
        64,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Compact Header
                HigPageHeader(
                  title: 'Weigh Cattle',
                  subtitle:
                      'Add one or several photos — confirm each yellow sticker and manage your weighing queue in one place.',
                  trailing: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      HigButton(
                        label: 'Photo Tips',
                        icon: CupertinoIcons.lightbulb,
                        secondary: true,
                        expand: false,
                        height: isMobile ? 40 : 44,
                        onPressed: _openPhotoTipsSheet,
                      ),
                      HigButton(
                        label: '$linkedTag · ${unit.symbol}',
                        icon: CupertinoIcons.slider_horizontal_3,
                        secondary: true,
                        expand: false,
                        height: isMobile ? 40 : 44,
                        onPressed: _openCalibrationModal,
                      ),
                    ],
                  ),
                ),

                // 2. Single Compact Add & Sticker Defaults Bar (Always at Top!)
                if (safeAnimalId != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: c.accentSubtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.tag_fill, size: 15, color: c.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'New photos will save under $linkedTag',
                            style: TextStyle(
                              color: c.label,
                              fontSize: 13.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () =>
                              setState(() => _selectedAnimalId = null),
                          child: Text(
                            'Switch to Quick Weigh ×',
                            style: TextStyle(
                              color: c.accent,
                              fontSize: 12.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                BentoTile(
                  padding: EdgeInsets.all(isMobile ? 15 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          HigButton(
                            label: 'Choose Photos',
                            icon: CupertinoIcons.photo_on_rectangle,
                            expand: false,
                            height: 44,
                            onPressed: _pickMultiFiles,
                          ),
                          HigButton(
                            label: 'Camera',
                            icon: CupertinoIcons.camera,
                            secondary: true,
                            expand: false,
                            height: 44,
                            onPressed: _pickCamera,
                          ),
                          if (state.sampleImages.isNotEmpty)
                            HigButton(
                              label:
                                  'Sample Cows (${state.sampleImages.length})',
                              icon: CupertinoIcons.sparkles,
                              secondary: true,
                              expand: false,
                              height: 44,
                              onPressed: () =>
                                  _openSampleCattleSheet(safeAnimalId),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InlineItemStickerCmBar(
                        currentCm: state.sessionStickerCm,
                        savedCustomSizes: state.savedCustomStickerSizes,
                        sessionMode: true,
                        onSelectPreset: state.setSessionStickerCm,
                        onRemoveCustom: state.removeCustomStickerSize,
                        onOpenCustom: _openCalibrationModal,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (state.errorMessage != null) ...[
                  HigBanner(
                    message: AppState.friendlyErrorMessage(state.errorMessage),
                  ),
                  const SizedBox(height: 14),
                ],

                // 3. ONE Unified Queue Workspace (No Split Top/Bottom!)
                if (orderedItems.isEmpty)
                  _EmptyWeighDropzone(
                    sampleCount: state.sampleImages.length,
                    onPickGallery: _pickMultiFiles,
                    onPickCamera: _pickCamera,
                    onOpenSamples: state.sampleImages.isNotEmpty
                        ? () => _openSampleCattleSheet(safeAnimalId)
                        : null,
                  )
                else
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final isDesktopSplit = constraints.maxWidth >= 920;

                      if (!isDesktopSplit) {
                        // MOBILE & TABLET: Single Unified Inline-Expandable Queue!
                        return _buildUnifiedQueueSection(
                          context: context,
                          c: c,
                          state: state,
                          unit: unit,
                          orderedItems: orderedItems,
                          filteredItems: filteredItems,
                          inlineAccordion: true,
                        );
                      }

                      // DESKTOP: Master Queue on Left (5-col) + Active Inspector on Right (7-col)
                      final activeItem =
                          state.activeQueueItem ?? orderedItems.first;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildUnifiedQueueSection(
                              context: context,
                              c: c,
                              state: state,
                              unit: unit,
                              orderedItems: orderedItems,
                              filteredItems: filteredItems,
                              inlineAccordion: false,
                            ),
                          ),
                          const SizedBox(width: 22),
                          Expanded(
                            flex: 7,
                            child: BentoTile(
                              title: _stageTitle(unit, activeItem),
                              subtitle:
                                  '${_stageEyebrow(state, activeItem)} — ${_stageSubtitle(unit, activeItem)}',
                              child: _buildItemDetailBody(
                                context,
                                c,
                                state,
                                unit,
                                activeItem,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnifiedQueueSection({
    required BuildContext context,
    required HigColors c,
    required AppState state,
    required WeightUnit unit,
    required List<WeighQueueItem> orderedItems,
    required List<WeighQueueItem> filteredItems,
    required bool inlineAccordion,
  }) {
    final hasReorderableItems = orderedItems.any(
      (i) =>
          i.stage == QueueStage.queuedForEstimation ||
          i.stage == QueueStage.awaitingApproval,
    );

    return BentoTile(
      padding: const EdgeInsets.all(16),
      title: 'Animals in Queue (${orderedItems.length})',
      subtitle: inlineAccordion
          ? (hasReorderableItems
                ? 'Tap any animal to expand/collapse. Use ↑ ↓ to reorder or ⚡ Now to weigh immediately.'
                : 'Tap any animal below to view its sticker ring or weight details.')
          : (hasReorderableItems
                ? 'Use ↑ ↓ to move animals up or down, or ⚡ Now to weigh next.'
                : null),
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
          // Filter Tabs + Batch Actions
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FilterChipButton(
                label: 'All (${orderedItems.length})',
                active: _queueFilter == QueueFilter.all,
                onTap: () => setState(() => _queueFilter = QueueFilter.all),
              ),
              _FilterChipButton(
                label: 'Confirm (${state.queueAwaitingApprovalCount})',
                active: _queueFilter == QueueFilter.needsCheck,
                onTap: () =>
                    setState(() => _queueFilter = QueueFilter.needsCheck),
              ),
              _FilterChipButton(
                label: 'In Line (${state.queueProcessingCount})',
                active: _queueFilter == QueueFilter.inProgress,
                onTap: () =>
                    setState(() => _queueFilter = QueueFilter.inProgress),
              ),
              _FilterChipButton(
                label:
                    'Done (${state.queueCompletedCount + state.queueFailedCount})',
                active: _queueFilter == QueueFilter.done,
                onTap: () => setState(() => _queueFilter = QueueFilter.done),
              ),
            ],
          ),
          if (state.queueAwaitingApprovalCount > 1 ||
              state.queueFailedCount > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (state.queueAwaitingApprovalCount > 1)
                  HigButton(
                    label:
                        'Confirm All (${state.queueAwaitingApprovalCount})',
                    icon: CupertinoIcons.checkmark_alt_circle_fill,
                    height: 36,
                    expand: false,
                    onPressed: state.approveAllAwaitingQueueItems,
                  ),
                if (state.queueFailedCount > 0)
                  HigButton(
                    label: 'Retry Failed (${state.queueFailedCount})',
                    icon: CupertinoIcons.refresh,
                    secondary: true,
                    height: 36,
                    expand: false,
                    onPressed: state.retryAllFailedQueueItems,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),

          if (filteredItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Text(
                'No animals in this filter right now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < filteredItems.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final qItem = filteredItems[i];
                      final isSelected = state.activeQueueItemId == qItem.id;
                      final qPos = state.estimationQueuePosition(qItem.id);
                      final canUp = state.canMoveQueueItemUp(qItem.id);
                      final canDown = state.canMoveQueueItemDown(qItem.id);
                      final canWeighNow = state.canPreemptAndWeighNow(qItem.id);

                      return _UnifiedQueueCard(
                        item: qItem,
                        unit: unit,
                        queuePosition: qPos,
                        selected: isSelected,
                        inlineAccordion: inlineAccordion,
                        canMoveUp: canUp,
                        canMoveDown: canDown,
                        canWeighNow: canWeighNow,
                        onTapHeader: () {
                          if (inlineAccordion && isSelected) {
                            state.selectQueueItem(null);
                          } else {
                            state.selectQueueItem(qItem.id);
                          }
                        },
                        onMoveUp: canUp
                            ? () => state.moveQueueItemUp(qItem.id)
                            : null,
                        onMoveDown: canDown
                            ? () => state.moveQueueItemDown(qItem.id)
                            : null,
                        onWeighNow: canWeighNow
                            ? () => state.preemptAndWeighNow(qItem.id)
                            : null,
                        onRemove: () => state.removeQueueItem(qItem.id),
                        expandedBody: (inlineAccordion && isSelected)
                            ? _buildItemDetailBody(
                                context,
                                c,
                                state,
                                unit,
                                qItem,
                              )
                            : null,
                      );
                    },
                  ),
                  if (i < filteredItems.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
        ],
      ),
    );
  }

  String _stageEyebrow(AppState state, WeighQueueItem item) {
    return switch (item.stage) {
      QueueStage.detectingSticker => 'Step 1 of 3 · Detecting Sticker',
      QueueStage.awaitingApproval => 'Step 2 of 3 · Confirm Yellow Sticker',
      QueueStage.queuedForEstimation =>
        'Step 3 of 3 · Position #${state.estimationQueuePosition(item.id) ?? 1} in Line',
      QueueStage.estimatingWeight => 'Step 3 of 3 · Measuring Weight',
      QueueStage.completed => 'Completed · Weight Ready',
      QueueStage.failed => 'Action Needed · Retry',
    };
  }

  String _stageTitle(WeightUnit unit, WeighQueueItem item) {
    if (item.stage == QueueStage.completed && item.result != null) {
      final res = item.result!;
      final formatted = unit.formatKg(res.weightKg);
      final kgNote = unit != WeightUnit.kg
          ? ' (${res.weightKg.toStringAsFixed(1)} kg)'
          : '';
      return '$formatted$kgNote';
    }
    return item.filename;
  }

  String _stageSubtitle(WeightUnit unit, WeighQueueItem item) {
    return switch (item.stage) {
      QueueStage.detectingSticker =>
        'Calculating dimensions and locating the ${item.stickerCm.toStringAsFixed(1)} cm yellow sticker…',
      QueueStage.awaitingApproval =>
        'Check that the green circle wraps the yellow sticker tightly, then tap Confirm & Weigh.',
      QueueStage.queuedForEstimation =>
        'Sticker confirmed (${item.stickerCm.toStringAsFixed(1)} cm). Waiting for its turn in the 3D estimator.',
      QueueStage.estimatingWeight =>
        'Extracting 9 body landmarks, 3D chest depth, and 102 geometric descriptors…',
      QueueStage.completed =>
        item.knownActualKg != null && item.result != null
            ? '${item.filename}  •  Scale: ${unit.formatKg(item.knownActualKg!)} (±${unit.formatKg((item.result!.weightKg - item.knownActualKg!).abs())})'
            : '${item.filename}  •  Calibrated with ${item.stickerCm.toStringAsFixed(1)} cm sticker',
      QueueStage.failed => AppState.friendlyErrorMessage(item.errorMessage),
    };
  }

  Widget _buildItemDetailBody(
    BuildContext context,
    HigColors c,
    AppState state,
    WeightUnit unit,
    WeighQueueItem item,
  ) {
    // 1. Finding Sticker
    if (item.stage == QueueStage.detectingSticker) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StageStepTracker(activeStep: 1),
          const SizedBox(height: 14),
          Text(
            'Calculating dimensions… locating the ${item.stickerCm.toStringAsFixed(1)} cm yellow sticker.',
            style: TextStyle(color: c.secondaryLabel, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: Image.memory(item.imageBytes, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 14),
          HigButton(
            label: 'Cancel Upload',
            icon: CupertinoIcons.xmark,
            secondary: true,
            destructive: true,
            expand: true,
            onPressed: () => state.cancelQueueItem(item.id),
          ),
        ],
      );
    }

    // 2. Confirm Sticker Ring (Auto-detected + Optional True-Circle Hand Adjustment)
    if (item.stage == QueueStage.awaitingApproval && item.hasUsableSticker) {
      final prev = item.stickerPreview;
      final effCx = item.effectiveCenterX ?? 0.0;
      final effCy = item.effectiveCenterY ?? 0.0;
      final effR = item.effectiveRadiusPx ?? 20.0;
      final effDiamPx = effR * 2.0;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StageStepTracker(activeStep: 2),
          const SizedBox(height: 14),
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
          const SizedBox(height: 12),
          // Always-visible Ear Tag selector + inline "+ New Tag" (never disappears when herd is empty!)
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: state.animals.any((a) => a.id == item.animalId)
                      ? item.animalId
                      : null,
                  dropdownColor: c.cardSolid,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Save Under Animal Ear Tag',
                    prefixIcon: Icon(CupertinoIcons.tag, size: 16),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Quick Weigh (Unlinked)'),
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
                  onChanged: (val) => state.setQueueItemAnimal(item.id, val),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Create new ear tag',
                style: IconButton.styleFrom(backgroundColor: c.surfaceWell),
                onPressed: () async {
                  final created = await showAnimalProfileFormDialog(
                    context,
                    allowInitialWeight: false,
                  );
                  if (created != null) {
                    setState(() => _selectedAnimalId = created.id);
                    state.setQueueItemAnimal(item.id, created.id);
                  }
                },
                icon: Icon(CupertinoIcons.plus, size: 18, color: c.accent),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (ctx, cns) {
              Future<void> openZoomEditor() async {
                final coords = await showManualStickerCircleDialog(
                  context,
                  item: item,
                  onResetToAuto: () =>
                      state.clearQueueItemManualSticker(item.id),
                );
                if (coords != null) {
                  state.setQueueItemManualSticker(
                    item.id,
                    centerX: coords.centerX,
                    centerY: coords.centerY,
                    radiusPx: coords.radiusPx,
                  );
                }
              }

              final sideBySide = cns.maxWidth >= 520;
              final fullPreview = GestureDetector(
                onTap: openZoomEditor,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      children: [
                        item.hasManualSticker || prev == null
                            ? ManualStickerOverlayPreview(
                                imageBytes: item.imageBytes,
                                centerX: effCx,
                                centerY: effCy,
                                radiusPx: effR,
                                height: 230,
                              )
                            : _decodeB64Image(
                                prev.previewPngBase64,
                                height: 230,
                              ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xC20F172A),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.search,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Tap to zoom 14×',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
              final zoomBox = GestureDetector(
                onTap: openZoomEditor,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.surfaceWell,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: item.hasManualSticker || prev == null
                              ? ManualStickerOverlayPreview(
                                  imageBytes: item.imageBytes,
                                  centerX: effCx,
                                  centerY: effCy,
                                  radiusPx: effR,
                                  height: 135,
                                  zoomCrop: true,
                                )
                              : _decodeB64Image(
                                  prev.zoomPngBase64,
                                  height: 135,
                                ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.hasManualSticker
                              ? 'Manual Circle Set ✓'
                              : 'Zoomed Sticker Lock',
                          style: TextStyle(
                            color: item.hasManualSticker ? c.accent : c.label,
                            fontSize: 13.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.stickerCm.toStringAsFixed(1)} cm  •  ${effDiamPx.toStringAsFixed(0)} px wide',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 12.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
              if (!sideBySide) {
                return Column(
                  children: [
                    fullPreview,
                    const SizedBox(height: 10),
                    zoomBox,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 3, child: fullPreview),
                  const SizedBox(width: 14),
                  Expanded(flex: 2, child: zoomBox),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          // Optional Hand-Adjusted True Circle Bar (with explicit accuracy warning!)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: item.hasManualSticker
                  ? c.amber.withValues(alpha: c.isDark ? 0.16 : 0.10)
                  : c.surfaceWell,
              borderRadius: BorderRadius.circular(12),
              border: item.hasManualSticker
                  ? Border.all(color: c.amber.withValues(alpha: 0.42))
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1.5),
                      child: Icon(
                        CupertinoIcons.exclamationmark_triangle_fill,
                        size: 14.5,
                        color: c.amber,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        item.hasManualSticker
                            ? 'Manual circle active — small hand errors shift 3D weight heavily. Tap Reset Auto if the automatic lock was already close.'
                            : 'Only adjust if the detected ring is obviously too small, too large, or off the sticker — hand tweaks usually worsen accuracy.',
                        style: TextStyle(
                          color: item.hasManualSticker
                              ? c.label
                              : c.secondaryLabel,
                          fontSize: 12.3,
                          height: 1.36,
                          fontWeight: item.hasManualSticker
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (item.hasManualSticker && prev != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: c.cardSolid,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          onPressed: () =>
                              state.clearQueueItemManualSticker(item.id),
                          icon: Icon(
                            CupertinoIcons.arrow_counterclockwise,
                            size: 13,
                            color: c.accent,
                          ),
                          label: Text(
                            'Reset Auto',
                            style: TextStyle(
                              color: c.accent,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: c.cardSolid,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        onPressed: () async {
                          final coords = await showManualStickerCircleDialog(
                            context,
                            item: item,
                            onResetToAuto: () =>
                                state.clearQueueItemManualSticker(item.id),
                          );
                          if (coords != null) {
                            state.setQueueItemManualSticker(
                              item.id,
                              centerX: coords.centerX,
                              centerY: coords.centerY,
                              radiusPx: coords.radiusPx,
                            );
                          }
                        },
                        icon: Icon(
                          CupertinoIcons.search,
                          size: 14,
                          color: c.accent,
                        ),
                        label: Text(
                          item.hasManualSticker
                              ? 'Zoom & Edit Circle'
                              : 'Zoom & Adjust Circle (If Wrong)',
                          style: TextStyle(
                            color: c.accent,
                            fontSize: 12.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ResponsiveActionButtons(
            primaryFlex: 2,
            primary: HigButton(
              label: state.queueAwaitingApprovalCount > 1
                  ? 'Confirm & Next (${state.queueAwaitingApprovalCount - 1} more)'
                  : 'Confirm & Weigh',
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
      );
    }

    // 3A. Waiting in Line
    if (item.stage == QueueStage.queuedForEstimation) {
      final pos = state.estimationQueuePosition(item.id) ?? 1;
      final canWeighNow = state.canPreemptAndWeighNow(item.id);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StageStepTracker(activeStep: 3),
          const SizedBox(height: 14),
          if (item.stickerPreview != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: _decodeB64Image(
                item.stickerPreview!.previewPngBase64,
                height: 210,
              ),
            ),
          const SizedBox(height: 14),
          if (canWeighNow) ...[
            HigButton(
              label: 'Weigh Right Now (Pause Current & Jump Ahead)',
              icon: CupertinoIcons.bolt_fill,
              expand: true,
              onPressed: () => state.preemptAndWeighNow(item.id),
            ),
            const SizedBox(height: 10),
          ],
          _ResponsiveActionButtons(
            primary: pos > 1
                ? HigButton(
                    label: 'Move to #1 Next',
                    icon: CupertinoIcons.arrow_up_circle_fill,
                    secondary: true,
                    expand: true,
                    onPressed: () => state.prioritizeQueueItemNext(item.id),
                  )
                : HigButton(
                    label: 'Collapse Preview',
                    icon: CupertinoIcons.chevron_up,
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
      );
    }

    // 3B. Actively Calculating Weight
    if (item.stage == QueueStage.estimatingWeight) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StageStepTracker(activeStep: 3),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: c.accentSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    CupertinoIcons.info_circle_fill,
                    size: 16,
                    color: c.accent,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Running safely on your server (~2–5s on GPU) — you can minimize the app and KiloMoo will sync the result when you return.',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.38,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (item.stickerPreview != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: _decodeB64Image(
                item.stickerPreview!.previewPngBase64,
                height: 215,
              ),
            ),
          const SizedBox(height: 14),
          HigButton(
            label: 'Cancel Prediction',
            icon: CupertinoIcons.xmark_circle,
            secondary: true,
            destructive: true,
            expand: true,
            onPressed: () => state.cancelQueueItem(item.id),
          ),
        ],
      );
    }

    // 4. Completed
    if (item.stage == QueueStage.completed && item.result != null) {
      final res = item.result!;
      final matchedRecord = res.measurementId != null
          ? state.recentMeasurements
                .where((m) => m.id == res.measurementId)
                .firstOrNull
          : null;
      final loggedRealKg = matchedRecord?.actualKg ?? item.knownActualKg;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            decoration: BoxDecoration(
              color: c.surfaceWell,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Photo Estimate',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unit.formatKg(res.weightKg),
                        style: TextStyle(
                          color: c.label,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      if (loggedRealKg != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Real weight logged: ${unit.formatKg(loggedRealKg)}',
                          style: TextStyle(
                            color: c.accent,
                            fontSize: 12.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (matchedRecord != null)
                  HigButton(
                    label: loggedRealKg != null
                        ? 'Edit Real Weight'
                        : '+ Log Real Weight',
                    secondary: true,
                    expand: false,
                    height: 38,
                    onPressed: () {
                      showLogRealWeightDialog(
                        context,
                        existingRecord: matchedRecord,
                        onCreateNewAnimal: (ctx) =>
                            showAnimalProfileFormDialog(
                              ctx,
                              allowInitialWeight: false,
                            ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: _decodeB64Image(res.overlayPngBase64, height: 240),
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (ctx) {
              final linkedId = matchedRecord?.animalId ?? res.animalId;
              final linkedAnimal = linkedId != null
                  ? state.animals.where((a) => a.id == linkedId).firstOrNull
                  : null;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  HigButton(
                    label: 'Full Result & Overlay',
                    icon: CupertinoIcons.arrow_up_right_square,
                    expand: false,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ResultScreen(
                            result: res,
                            originalBytes: item.imageBytes,
                            initialActualKg: loggedRealKg,
                          ),
                        ),
                      );
                    },
                  ),
                  if (linkedAnimal != null)
                    HigButton(
                      label: 'Open ${linkedAnimal.tag} Growth →',
                      icon: CupertinoIcons.graph_circle,
                      secondary: true,
                      expand: false,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AnimalDetailScreen(
                              animalId: linkedAnimal.id,
                              initialTag: linkedAnimal.tag,
                              onWeighAnimal: () => Navigator.of(context).pop(),
                            ),
                          ),
                        );
                      },
                    )
                  else if (matchedRecord != null)
                    HigButton(
                      label: 'Assign Ear Tag',
                      icon: CupertinoIcons.tag,
                      secondary: true,
                      expand: false,
                      onPressed: () {
                        showLogRealWeightDialog(
                          context,
                          existingRecord: matchedRecord,
                          onCreateNewAnimal: (c2) =>
                              showAnimalProfileFormDialog(
                                c2,
                                allowInitialWeight: false,
                              ),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ],
      );
    }

    // 5. Failed / Needs Retry (Includes Manual Circle Rescue!)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppState.friendlyErrorMessage(item.errorMessage),
          style: TextStyle(
            color: c.red,
            fontSize: 13.4,
            fontWeight: FontWeight.w600,
            height: 1.42,
          ),
        ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 12),
        HigButton(
          label: 'Place Sticker Circle by Hand',
          icon: CupertinoIcons.circle_grid_3x3,
          secondary: true,
          expand: true,
          onPressed: () async {
            final coords = await showManualStickerCircleDialog(
              context,
              item: item,
            );
            if (coords != null) {
              state.setQueueItemManualSticker(
                item.id,
                centerX: coords.centerX,
                centerY: coords.centerY,
                radiusPx: coords.radiusPx,
              );
            }
          },
        ),
        const SizedBox(height: 10),
        _ResponsiveActionButtons(
          primary: HigButton(
            label: 'Try Auto Again',
            icon: CupertinoIcons.refresh,
            expand: true,
            onPressed: () => state.retryQueueItem(item.id),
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
    );
  }
}

class _EmptyWeighDropzone extends StatelessWidget {
  const _EmptyWeighDropzone({
    required this.sampleCount,
    required this.onPickGallery,
    required this.onPickCamera,
    this.onOpenSamples,
  });

  final int sampleCount;
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback? onOpenSamples;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return BentoTile(
      child: GestureDetector(
        onTap: onPickGallery,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
          decoration: BoxDecoration(
            color: c.surfaceWell,
            borderRadius: BorderRadius.circular(18),
          ),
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
                  CupertinoIcons.viewfinder,
                  size: 25,
                  color: c.accent,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Your Weighing Queue Is Empty',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: c.label,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  'Upload one or several side-view cattle photos. Every photo appears right here in a single queue where you confirm the sticker, reorder priority, and get weights.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.8,
                    height: 1.48,
                  ),
                ),
              ),
              if (onOpenSamples != null && sampleCount > 0) ...[
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: onOpenSamples,
                  icon: Icon(
                    CupertinoIcons.sparkles,
                    size: 15,
                    color: c.accent,
                  ),
                  label: Text(
                    'Or try $sampleCount ready-loaded sample cattle →',
                    style: TextStyle(
                      color: c.accent,
                      fontSize: 13.6,
                      fontWeight: FontWeight.w700,
                    ),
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

class _UnifiedQueueCard extends StatelessWidget {
  const _UnifiedQueueCard({
    required this.item,
    required this.unit,
    required this.selected,
    required this.inlineAccordion,
    required this.onTapHeader,
    required this.onRemove,
    this.queuePosition,
    this.canMoveUp = false,
    this.canMoveDown = false,
    this.canWeighNow = false,
    this.onMoveUp,
    this.onMoveDown,
    this.onWeighNow,
    this.expandedBody,
  });

  final WeighQueueItem item;
  final WeightUnit unit;
  final bool selected;
  final bool inlineAccordion;
  final VoidCallback onTapHeader;
  final VoidCallback onRemove;
  final int? queuePosition;
  final bool canMoveUp;
  final bool canMoveDown;
  final bool canWeighNow;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onWeighNow;
  final Widget? expandedBody;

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
          QueueStage.awaitingApproval => (
            'Confirm sticker',
            c.amber,
            false,
          ),
          QueueStage.queuedForEstimation => (
            queuePosition == 1
                ? 'Next up (#1)'
                : 'In line (#${queuePosition ?? 1})',
            c.accent,
            false,
          ),
          QueueStage.estimatingWeight => (
            'Calculating now…',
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      decoration: BoxDecoration(
        color: selected ? c.cardSolid : c.surfaceWell,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? c.accent : c.separator,
          width: selected ? 1.4 : 1.0,
        ),
        boxShadow: selected ? c.cardShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Always-visible Queue Row Header
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTapHeader,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 6, 10),
              child: Row(
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          item.imageBytes,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                      if (queuePosition != null)
                        Positioned(
                          left: 3,
                          top: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '#$queuePosition',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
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
                            fontSize: 13.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (spinning) ...[
                              const CupertinoActivityIndicator(radius: 6),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                '$statusText · ${item.stickerCm.toStringAsFixed(1)} cm',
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
                  // Instant Preempt Button ("Now") when waiting behind an active job
                  if (canWeighNow && onWeighNow != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Tooltip(
                        message: 'Weigh right now (pause current)',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: onWeighNow,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.bolt_fill,
                                  size: 11,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 3),
                                Text(
                                  'Now',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (canMoveUp && onMoveUp != null)
                    IconButton(
                      tooltip: 'Move up in queue',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        CupertinoIcons.arrow_up_circle_fill,
                        size: 20,
                        color: c.accent,
                      ),
                      onPressed: onMoveUp,
                    ),
                  if (canMoveDown && onMoveDown != null)
                    IconButton(
                      tooltip: 'Move down in queue',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        CupertinoIcons.arrow_down_circle,
                        size: 19,
                        color: c.secondaryLabel,
                      ),
                      onPressed: onMoveDown,
                    ),
                  if (inlineAccordion)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Icon(
                        selected
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        size: 14,
                        color: c.secondaryLabel,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Remove from queue',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      CupertinoIcons.xmark,
                      size: 15,
                      color: c.tertiaryLabel,
                    ),
                    onPressed: onRemove,
                  ),
                ],
              ),
            ),
          ),

          // Inline Expanded Detail Panel (Mobile / Tablet Accordion)
          if (expandedBody != null) ...[
            Divider(height: 1, thickness: 0.8, color: c.separator),
            Padding(
              padding: const EdgeInsets.all(14),
              child: expandedBody!,
            ),
          ],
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
            borderRadius: BorderRadius.circular(10),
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
    this.sessionMode = false,
  });

  final double currentCm;
  final List<double> savedCustomSizes;
  final ValueChanged<double> onSelectPreset;
  final ValueChanged<double> onRemoveCustom;
  final VoidCallback onOpenCustom;
  final bool completedMode;
  final bool sessionMode;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final is44 = (currentCm - 4.4).abs() < 0.05;
    final is200 = (currentCm - 20.0).abs() < 0.05;
    final matchesSaved = savedCustomSizes.any(
      (s) => (s - currentCm).abs() < 0.05,
    );

    final headingText = completedMode
        ? 'Sticker Used: ${currentCm.toStringAsFixed(1)} cm (tap another size to recalculate)'
        : (sessionMode
              ? 'Default Sticker Size for New Uploads'
              : 'Sticker Size for This Photo');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.circle_grid_hex, size: 15, color: c.amber),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  headingText,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MiniCmChip(
                label: '4.4 cm · Sample',
                active: is44,
                onTap: () => onSelectPreset(4.4),
              ),
              _MiniCmChip(
                label: '20.0 cm · Field',
                active: is200,
                onTap: () => onSelectPreset(20.0),
              ),
              for (final customCm in savedCustomSizes)
                _MiniCmChip(
                  label: '${customCm.toStringAsFixed(1)} cm · Saved',
                  active: (currentCm - customCm).abs() < 0.05,
                  onTap: () => onSelectPreset(customCm),
                  onRemove: () => onRemoveCustom(customCm),
                ),
              _MiniCmChip(
                label: (!is44 && !is200 && !matchesSaved)
                    ? '${currentCm.toStringAsFixed(1)} cm · Custom ✎'
                    : 'Custom…',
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
          padding: EdgeInsets.fromLTRB(
            active ? 9 : 11,
            6.5,
            onRemove != null ? 8 : 11,
            6.5,
          ),
          decoration: BoxDecoration(
            color: active ? c.accent : c.cardSolid,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? c.accent : c.separator,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (active) ...[
                const Icon(
                  CupertinoIcons.checkmark_circle_fill,
                  size: 13.5,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : c.label,
                  fontSize: 12.3,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 5),
                GestureDetector(
                  onTap: onRemove,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 13.5,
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

class _SampleCowCard extends StatelessWidget {
  const _SampleCowCard({
    required this.item,
    required this.unit,
    required this.imageUrl,
    this.alreadyQueued = false,
    this.onTap,
  });

  final SampleImageItem item;
  final WeightUnit unit;
  final String imageUrl;
  final bool alreadyQueued;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final displayTitle = item.actualKg != null
        ? '${item.filename.split('_').first} · ${unit.formatKg(item.actualKg!)}'
        : item.label;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: alreadyQueued ? c.accentSubtle : c.surfaceWell,
          borderRadius: BorderRadius.circular(13),
          border: alreadyQueued
              ? Border.all(color: c.accent.withValues(alpha: 0.45))
              : null,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.network(
                imageUrl,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 52,
                  height: 52,
                  color: c.cardSolid,
                  child: Icon(CupertinoIcons.photo, color: c.secondaryLabel),
                ),
              ),
            ),
            const SizedBox(width: 10),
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
                      fontSize: 12.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    alreadyQueued ? 'Added to queue ✓' : '+ Add to queue',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: c.accent,
                      fontSize: 11.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: c.cardSolid,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: c.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 12.5,
                    height: 1.42,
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.fromLTRB(12, 7.5, onRemove != null ? 8 : 12, 7.5),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.surfaceWell,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : c.label,
                fontSize: 12.4,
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
        if (constraints.maxWidth < 460) {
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

class _StageStepTracker extends StatelessWidget {
  const _StageStepTracker({required this.activeStep});

  final int activeStep;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    const labels = ['1. Sticker', '2. Confirm', '3. Weight'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: (i + 1) <= activeStep ? c.accent : c.surfaceWell,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: (i + 1) == activeStep
                        ? c.accent
                        : ((i + 1) < activeStep ? c.label : c.tertiaryLabel),
                    fontSize: 11.6,
                    fontWeight: (i + 1) == activeStep
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (i < labels.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}
