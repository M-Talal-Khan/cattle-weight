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
  bool _showPhotoTips = false;
  bool _showMobileSamples = false;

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
    final isMobile = viewportW < 600;
    final horizontalPad = isMobile
        ? 16.0
        : (viewportW * 0.035).clamp(18.0, 42.0);
    final stickerTagLabel = (state.sessionStickerCm - 4.4).abs() < 0.05
        ? '4.4 cm · Sample'
        : ((state.sessionStickerCm - 20.0).abs() < 0.05
              ? '20.0 cm · Field'
              : '${state.sessionStickerCm.toStringAsFixed(1)} cm · Custom');

    Widget buildSamplesSection({required bool collapsible}) {
      if (state.sampleImages.isEmpty) return const SizedBox.shrink();
      final expanded = !collapsible || _showMobileSamples;
      return BentoTile(
        padding: EdgeInsets.all(isMobile ? 16 : 22),
        eyebrow: 'Test Without Taking a Photo',
        title: 'Sample Cattle (${state.sampleImages.length} photos · 4.4 cm)',
        subtitle: expanded
            ? 'Tap any sample cow to add it to your queue and test sticker detection right away.'
            : 'Tap to browse ${state.sampleImages.length} pre-loaded test cattle photos.',
        trailing: collapsible
            ? TextButton.icon(
                onPressed: () =>
                    setState(() => _showMobileSamples = !_showMobileSamples),
                icon: Icon(
                  expanded
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                  size: 14,
                  color: c.accent,
                ),
                label: Text(
                  expanded ? 'Hide' : 'Show',
                  style: TextStyle(
                    color: c.accent,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : null,
        onTap: collapsible && !expanded
            ? () => setState(() => _showMobileSamples = true)
            : null,
        child: expanded
            ? SizedBox(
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
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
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
              )
            : const SizedBox.shrink(),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        isMobile ? 18 : 34,
        horizontalPad,
        64,
      ),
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
                    subtitle: isMobile
                        ? 'Snap or upload a side photo, confirm the yellow sticker ring, and get the weight.'
                        : 'Upload one or multiple side photos, confirm the round sticker, and view weights in ${unit.fullName.toLowerCase()}.',
                    trailing: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        if (activeItem != null)
                          HigButton(
                            label: isMobile ? 'Add Photos' : 'Upload More Photos',
                            icon: CupertinoIcons.plus,
                            secondary: true,
                            expand: false,
                            height: isMobile ? 42 : 48,
                            onPressed: () => state.selectQueueItem(null),
                          ),
                        HigButton(
                          label: 'Options (${unit.symbol})',
                          icon: CupertinoIcons.slider_horizontal_3,
                          secondary: true,
                          expand: false,
                          height: isMobile ? 42 : 48,
                          onPressed: _openCalibrationModal,
                        ),
                      ],
                    ),
                  ),
                ),

                // Mobile: Compact above-the-fold control bar; Desktop: 4 summary cards
                FadeSlideIn(
                  delayMs: 40,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 760;
                      if (!wide) {
                        return _MobileSessionControlBar(
                          stickerLabel: stickerTagLabel,
                          animalLabel: linkedTag,
                          unitLabel: unit.symbol,
                          onOpenOptions: _openCalibrationModal,
                        );
                      }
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
                          caption: stickerTagLabel,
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
                      return Row(
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            Expanded(child: cards[i]),
                            if (i < cards.length - 1) const SizedBox(width: 18),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                SizedBox(height: isMobile ? 16 : 24),

                // Desktop keeps Sample Cattle Strip near top; Mobile places Active Stage first!
                if (!isMobile && state.sampleImages.isNotEmpty) ...[
                  FadeSlideIn(
                    delayMs: 70,
                    child: buildSamplesSection(collapsible: false),
                  ),
                  const SizedBox(height: 24),
                ],

                if (state.errorMessage != null) ...[
                  HigBanner(
                    message: AppState.friendlyErrorMessage(state.errorMessage),
                  ),
                  const SizedBox(height: 16),
                ],

                // 8-col Active Photo Stage + 4-col Filterable Photo Queue
                FadeSlideIn(
                  delayMs: 90,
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
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (state.weighQueue.isNotEmpty) ...[
                              _CompactQueueSwitcherStrip(
                                items: state.orderedWeighQueue,
                                activeId: state.activeQueueItemId,
                                unit: unit,
                                positionOf: state.estimationQueuePosition,
                                onSelectAdd: () => state.selectQueueItem(null),
                                onSelectItem: state.selectQueueItem,
                              ),
                              const SizedBox(height: 14),
                            ],
                            stageWidget,
                            if (isMobile && state.sampleImages.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              buildSamplesSection(collapsible: true),
                            ],
                            const SizedBox(height: 18),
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
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    // 1. Upload / Add-Photos Tile
    if (item == null) {
      final tipsExpanded = !isMobile || _showPhotoTips;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BentoTile(
            eyebrow: 'Step 1 of 3 · Add Photos',
            title: 'Snap or Upload Side Photos',
            subtitle:
                'Select your sticker size below, then take a clear side-view photo or pick multiple photos from your gallery.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _InlineItemStickerCmBar(
                  currentCm: state.sessionStickerCm,
                  savedCustomSizes: state.savedCustomStickerSizes,
                  sessionMode: true,
                  onSelectPreset: state.setSessionStickerCm,
                  onRemoveCustom: state.removeCustomStickerSize,
                  onOpenCustom: _openCalibrationModal,
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _pickMultiFiles,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: isMobile ? 26 : 36,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceWell,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: c.cardSolid,
                              shape: BoxShape.circle,
                              boxShadow: c.cardShadow,
                            ),
                            child: Icon(
                              CupertinoIcons.photo_on_rectangle,
                              size: 23,
                              color: c.accent,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            kIsWeb
                                ? 'Click to choose one or multiple cattle photos'
                                : 'Tap to choose photos or snap with Camera below',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.label,
                              fontSize: isMobile ? 15.5 : 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'KiloMoo highlights the yellow sticker first so you can verify it before calculating weight.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 13.6,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _ResponsiveActionButtons(
                  primaryFlex: 2,
                  primary: HigButton(
                    label: 'Choose From Gallery',
                    icon: CupertinoIcons.photo,
                    expand: true,
                    onPressed: _pickMultiFiles,
                  ),
                  secondary: HigButton(
                    label: 'Take Photo',
                    icon: CupertinoIcons.camera,
                    secondary: true,
                    expand: true,
                    onPressed: _pickCamera,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          BentoTile(
            eyebrow: 'Before You Snap',
            title: 'Photo & Sticker Checklist',
            onTap: isMobile && !tipsExpanded
                ? () => setState(() => _showPhotoTips = true)
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onOpenStickerGuide != null)
                  TextButton(
                    onPressed: widget.onOpenStickerGuide,
                    child: Text(
                      'Sticker Guide →',
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (isMobile)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: tipsExpanded ? 'Hide tips' : 'Show tips',
                    onPressed: () =>
                        setState(() => _showPhotoTips = !_showPhotoTips),
                    icon: Icon(
                      tipsExpanded
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.chevron_down,
                      size: 16,
                      color: c.secondaryLabel,
                    ),
                  ),
              ],
            ),
            child: !tipsExpanded
                ? Text(
                    'Open shade · No night flash · Matte rigid 20 cm yellow disc · Clean wall with no other cattle behind. Tap to expand.',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 13.4,
                      height: 1.45,
                    ),
                  )
                : LayoutBuilder(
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
        eyebrow: 'Step 1 of 3 · Detecting Sticker',
        title: 'Calculating dimensions… (${item.filename})',
        subtitle:
            'Locating the cow outline and locking onto the ${item.stickerCm.toStringAsFixed(1)} cm yellow reference sticker.',
        trailing: const CupertinoActivityIndicator(radius: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _StageStepTracker(activeStep: 1),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: Image.memory(
                  item.imageBytes,
                  fit: BoxFit.contain,
                ),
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
        eyebrow: 'Step 2 of 3 · Confirm Yellow Sticker',
        title: 'Verify Sticker Ring (${item.filename})',
        subtitle:
            'Make sure the green circle wraps the yellow sticker tightly, and verify the sticker diameter below before calculating weight.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _StageStepTracker(activeStep: 2),
            const SizedBox(height: 16),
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
            if (state.animals.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: state.animals.any((a) => a.id == item.animalId)
                    ? item.animalId
                    : null,
                dropdownColor: c.cardSolid,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Save Weight Under Animal Ear Tag',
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
            ],
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (ctx, cns) {
                final sideBySide = cns.maxWidth >= 560;
                final fullPreview = ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _decodeB64Image(prev.previewPngBase64, height: 260),
                );
                final zoomBox = Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _decodeB64Image(prev.zoomPngBase64, height: 160),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Zoomed Sticker Lock',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.stickerCm.toStringAsFixed(1)} cm diameter  •  ${st.diameterPx.toStringAsFixed(0)} px wide',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12.8,
                        ),
                      ),
                    ],
                  ),
                );
                if (!sideBySide) {
                  return Column(
                    children: [
                      fullPreview,
                      const SizedBox(height: 12),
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
            const SizedBox(height: 18),
            _ResponsiveActionButtons(
              primaryFlex: 2,
              primary: HigButton(
                label: state.queueAwaitingApprovalCount > 1
                    ? 'Confirm & Next Photo (${state.queueAwaitingApprovalCount - 1} left)'
                    : 'Confirm & Calculate Weight',
                icon: CupertinoIcons.checkmark_alt,
                expand: true,
                onPressed: () => state.approveQueueItem(item.id),
              ),
              secondary: HigButton(
                label: 'Remove Photo',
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
      final pos = state.estimationQueuePosition(item.id) ?? 1;
      final isNextUp = pos <= 1;
      return BentoTile(
        eyebrow: isNextUp
            ? 'Step 3 of 3 · Next Up (#1)'
            : 'Step 3 of 3 · Waiting in Queue (#$pos)',
        title: isNextUp
            ? '${item.filename} is Next Up'
            : '${item.filename} is #$pos in Line',
        subtitle:
            'Sticker confirmed (${item.stickerCm.toStringAsFixed(1)} cm). Photos are weighed one by one so 3D depth estimation runs reliably.',
        trailing: MonoTag(
          text: isNextUp ? 'Next up (#1)' : 'Position #$pos',
          tint: c.accent,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _StageStepTracker(activeStep: 3),
            const SizedBox(height: 16),
            if (item.stickerPreview != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _decodeB64Image(
                  item.stickerPreview!.previewPngBase64,
                  height: 230,
                ),
              ),
            const SizedBox(height: 16),
            if (!isNextUp) ...[
              HigButton(
                label: 'Weigh This Cow Next (Move to #1)',
                icon: CupertinoIcons.arrow_up_circle_fill,
                expand: true,
                onPressed: () => state.prioritizeQueueItemNext(item.id),
              ),
              const SizedBox(height: 10),
            ],
            _ResponsiveActionButtons(
              primaryFlex: 2,
              primary: HigButton(
                label: 'Add or Check More Cattle',
                icon: CupertinoIcons.plus,
                secondary: !isNextUp,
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
        eyebrow: 'Step 3 of 3 · Calculating Weight',
        title: 'Measuring ${item.filename}…',
        subtitle:
            'Extracting 9 body landmarks, 3D chest depth, and 102 geometric measurements.',
        trailing: const CupertinoActivityIndicator(radius: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _StageStepTracker(activeStep: 3),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Keep KiloMoo open on screen (~20–30s) until finished. Minimizing or closing the app pauses the connection.',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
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
        eyebrow: 'Done · Weight Ready',
        title: '$formattedPred$kgNote',
        subtitle: item.knownActualKg != null
            ? '${item.filename}  •  Scale Weight: ${unit.formatKg(item.knownActualKg!)} (±${unit.formatKg(deltaKg!)})'
            : '${item.filename}  •  Calibrated with ${item.stickerCm.toStringAsFixed(1)} cm sticker',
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
              child: _decodeB64Image(res.overlayPngBase64, height: 270),
            ),
            const SizedBox(height: 18),
            _ResponsiveActionButtons(
              primaryFlex: 2,
              primary: HigButton(
                label: 'View Full Result & Details',
                icon: CupertinoIcons.arrow_up_right_square,
                expand: true,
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
              secondary: HigButton(
                label: 'Weigh Another',
                icon: CupertinoIcons.plus,
                secondary: true,
                expand: true,
                onPressed: () => state.selectQueueItem(null),
              ),
            ),
          ],
        ),
      );
    }

    // 6. Needs Retry
    return BentoTile(
      eyebrow: 'Needs Attention',
      title: 'Could Not Finish ${item.filename}',
      subtitle: AppState.friendlyErrorMessage(item.errorMessage),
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
          _ResponsiveActionButtons(
            primary: HigButton(
              label: 'Try Again',
              icon: CupertinoIcons.refresh,
              expand: true,
              onPressed: () => state.retryQueueItem(item.id),
            ),
            secondary: HigButton(
              label: 'Remove Photo',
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

  Widget _buildQueueRailTile(
    BuildContext context,
    HigColors c,
    AppState state,
    WeightUnit unit,
  ) {
    final allItems = state.orderedWeighQueue;
    final filtered = allItems
        .where((i) => _matchesFilter(i, _queueFilter))
        .toList();
    final awaitingIds = allItems
        .where((i) => i.stage == QueueStage.awaitingApproval)
        .map((i) => i.id)
        .toList();

    return BentoTile(
      eyebrow: 'Your Uploads',
      title: 'Photo Queue (${allItems.length})',
      subtitle: allItems.any((i) => i.stage == QueueStage.queuedForEstimation)
          ? 'Tap ↑ on any waiting animal to push it higher in line.'
          : null,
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
                label:
                    'Done (${state.queueCompletedCount + state.queueFailedCount})',
                active: _queueFilter == QueueFilter.done,
                onTap: () => setState(() => _queueFilter = QueueFilter.done),
              ),
            ],
          ),
          if (state.queueAwaitingApprovalCount > 1 ||
              state.queueFailedCount > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (state.queueAwaitingApprovalCount > 1)
                  HigButton(
                    label:
                        'Confirm All (${state.queueAwaitingApprovalCount})',
                    icon: CupertinoIcons.checkmark_alt_circle_fill,
                    height: 38,
                    expand: false,
                    onPressed: state.approveAllAwaitingQueueItems,
                  ),
                if (state.queueFailedCount > 0)
                  HigButton(
                    label: 'Retry Failed (${state.queueFailedCount})',
                    icon: CupertinoIcons.refresh,
                    secondary: true,
                    height: 38,
                    expand: false,
                    onPressed: state.retryAllFailedQueueItems,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),

          if (allItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(
                    CupertinoIcons.photo_on_rectangle,
                    size: 28,
                    color: c.tertiaryLabel,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No photos in queue yet.\nUpload a cattle photo or try a sample cow.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 13.8,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Text(
                'No photos in this filter right now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: Scrollbar(
                thumbVisibility: filtered.length > 5,
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(right: 4),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final qItem = filtered[i];
                    final qPos = state.estimationQueuePosition(qItem.id);
                    final canMoveUp =
                        (qItem.stage == QueueStage.queuedForEstimation &&
                            (qPos ?? 1) > 1) ||
                        (qItem.stage == QueueStage.awaitingApproval &&
                            awaitingIds.indexOf(qItem.id) > 0);
                    return _QueueItemCard(
                      item: qItem,
                      unit: unit,
                      queuePosition: qPos,
                      canMoveUp: canMoveUp,
                      selected: state.activeQueueItemId == qItem.id,
                      onTap: () => state.selectQueueItem(qItem.id),
                      onMoveUp: canMoveUp
                          ? () => state.moveQueueItemUp(qItem.id)
                          : null,
                      onRemove: () => state.removeQueueItem(qItem.id),
                    );
                  },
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
        ? 'Reference Sticker Used: ${currentCm.toStringAsFixed(1)} cm'
        : (sessionMode
              ? 'Reference Sticker Diameter (for new uploads)'
              : 'Reference Sticker Diameter (for this photo)');

    final helperText = completedMode
        ? 'Picked the wrong sticker size? Tap another size below to recalculate weight immediately.'
        : '4.4 cm is for sample test cows · 20.0 cm is for your printed field sticker. Tap to switch.';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.circle_grid_hex, size: 16, color: c.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  headingText,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 13.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                    : 'Custom size…',
                active: !is44 && !is200 && !matchesSaved,
                onTap: onOpenCustom,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            helperText,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 12.3,
              height: 1.38,
            ),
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
            active ? 10 : 12,
            7.5,
            onRemove != null ? 8 : 12,
            7.5,
          ),
          decoration: BoxDecoration(
            color: active ? c.accent : c.cardSolid,
            borderRadius: BorderRadius.circular(11),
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
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : c.label,
                  fontSize: 12.6,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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
    this.queuePosition,
    this.canMoveUp = false,
    this.onMoveUp,
  });

  final WeighQueueItem item;
  final WeightUnit unit;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final int? queuePosition;
  final bool canMoveUp;
  final VoidCallback? onMoveUp;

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
            'Tap to confirm sticker',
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

    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(11, 10, 6, 10),
          decoration: BoxDecoration(
            color: selected ? c.accentSubtle : c.surfaceWell,
            borderRadius: BorderRadius.circular(14),
            border: selected
                ? Border.all(color: c.accent.withValues(alpha: 0.45))
                : null,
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
              if (canMoveUp && onMoveUp != null)
                IconButton(
                  tooltip: 'Move up in queue',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    CupertinoIcons.arrow_up_circle_fill,
                    size: 19,
                    color: c.accent,
                  ),
                  onPressed: onMoveUp,
                ),
              IconButton(
                tooltip: 'Remove from queue',
                visualDensity: VisualDensity.compact,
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

class _MobileSessionControlBar extends StatelessWidget {
  const _MobileSessionControlBar({
    required this.stickerLabel,
    required this.animalLabel,
    required this.unitLabel,
    required this.onOpenOptions,
  });

  final String stickerLabel;
  final String animalLabel;
  final String unitLabel;
  final VoidCallback onOpenOptions;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return GestureDetector(
      onTap: onOpenOptions,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          boxShadow: c.cardShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _ControlBarPill(
                    icon: CupertinoIcons.circle_grid_hex,
                    tint: c.amber,
                    text: stickerLabel,
                  ),
                  _ControlBarPill(
                    icon: CupertinoIcons.tag,
                    tint: c.accent,
                    text: animalLabel,
                  ),
                  _ControlBarPill(
                    icon: CupertinoIcons.gauge,
                    tint: c.indigo,
                    text: unitLabel,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              CupertinoIcons.chevron_right,
              size: 15,
              color: c.tertiaryLabel,
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlBarPill extends StatelessWidget {
  const _ControlBarPill({
    required this.icon,
    required this.tint,
    required this.text,
  });

  final IconData icon;
  final Color tint;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tint),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: c.label,
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactQueueSwitcherStrip extends StatelessWidget {
  const _CompactQueueSwitcherStrip({
    required this.items,
    required this.activeId,
    required this.unit,
    required this.positionOf,
    required this.onSelectAdd,
    required this.onSelectItem,
  });

  final List<WeighQueueItem> items;
  final String? activeId;
  final WeightUnit unit;
  final int? Function(String id) positionOf;
  final VoidCallback onSelectAdd;
  final ValueChanged<String> onSelectItem;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          GestureDetector(
            onTap: onSelectAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: activeId == null ? c.accent : c.card,
                borderRadius: BorderRadius.circular(14),
                boxShadow: c.cardShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.plus_circle_fill,
                    size: 16,
                    color: activeId == null ? Colors.white : c.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Add',
                    style: TextStyle(
                      color: activeId == null ? Colors.white : c.label,
                      fontSize: 12.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          for (final item in items) ...[
            Builder(
              builder: (context) {
                final isSelected = activeId == item.id;
                final pos = positionOf(item.id);
                final (String tag, Color tint) = switch (item.stage) {
                  QueueStage.detectingSticker => ('Finding…', c.secondaryLabel),
                  QueueStage.awaitingApproval => ('Confirm', c.amber),
                  QueueStage.queuedForEstimation => (
                    pos == 1 ? '#1 Next' : '#${pos ?? 1}',
                    c.accent,
                  ),
                  QueueStage.estimatingWeight => ('Weighing…', c.accent),
                  QueueStage.completed => (
                    item.result != null
                        ? unit.formatKg(item.result!.weightKg)
                        : 'Done',
                    c.label,
                  ),
                  QueueStage.failed => ('Retry', c.red),
                };

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => onSelectItem(item.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.fromLTRB(7, 6, 11, 6),
                      decoration: BoxDecoration(
                        color: isSelected ? c.accentSubtle : c.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? c.accent : c.separator,
                          width: isSelected ? 1.4 : 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              item.imageBytes,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 88),
                                child: Text(
                                  item.filename,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tag,
                                style: TextStyle(
                                  color: tint,
                                  fontSize: 11.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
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
                    fontSize: 11.8,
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
