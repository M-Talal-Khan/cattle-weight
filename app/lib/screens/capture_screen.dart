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
  });

  final int? preselectedAnimalId;

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final _picker = ImagePicker();
  late double _stickerCm;
  int? _selectedAnimalId;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _selectedAnimalId = widget.preselectedAnimalId;
    _stickerCm = state.stickerDiameterCm;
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
    final cmCtrl = TextEditingController(text: _stickerCm.toStringAsFixed(1));

    final applied = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              title: const Text('Calibration & Target Profile'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Applied to newly queued cattle photographs.',
                      style: TextStyle(color: c.secondaryLabel, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    DropdownButtonFormField<int?>(
                      initialValue: tempAnimalId,
                      dropdownColor: c.cardSolid,
                      decoration: const InputDecoration(
                        labelText: 'Registered Animal Profile',
                        prefixIcon: Icon(CupertinoIcons.tag, size: 17),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Quick Scan (Unlinked)'),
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
                    TextField(
                      controller: cmCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Reference Sticker Diameter (cm)',
                        prefixIcon: Icon(CupertinoIcons.circle, size: 17),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PresetChip(
                          label: '10.0 cm Field Disc',
                          selected: cmCtrl.text.trim() == '10.0',
                          onTap: () => setModalState(() => cmCtrl.text = '10.0'),
                        ),
                        _PresetChip(
                          label: '4.4 cm Dataset',
                          selected: cmCtrl.text.trim() == '4.4',
                          onTap: () => setModalState(() => cmCtrl.text = '4.4'),
                        ),
                      ],
                    ),
                  ],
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
      setState(() {
        _selectedAnimalId = tempAnimalId;
        if (parsed != null && parsed >= 2.0 && parsed <= 30.0) {
          _stickerCm = parsed;
        }
      });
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
          stickerCm: _stickerCm,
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
        stickerCm: _stickerCm,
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

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final validAnimalIds = state.animals.map((a) => a.id).toSet();
    final safeAnimalId = validAnimalIds.contains(_selectedAnimalId)
        ? _selectedAnimalId
        : null;
    final linkedTag = safeAnimalId != null
        ? state.animals.firstWhere((a) => a.id == safeAnimalId).tag
        : 'Quick Scan';

    final activeItem = state.activeQueueItem;

    return ListView(
      padding: const EdgeInsets.fromLTRB(26, 26, 26, 48),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: HigPageHeader(
                    title: 'Weighing Studio',
                    subtitle:
                        'Queue multiple cattle photos, verify stickers on the fly, and let 3D estimations finish in the background.',
                    trailing: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        if (activeItem != null)
                          HigButton(
                            label: 'Add More Cattle',
                            icon: CupertinoIcons.plus,
                            secondary: true,
                            expand: false,
                            onPressed: () => state.selectQueueItem(null),
                          ),
                        HigButton(
                          label: 'Configure Calibration',
                          icon: CupertinoIcons.slider_horizontal_3,
                          secondary: true,
                          expand: false,
                          onPressed: _openCalibrationModal,
                        ),
                      ],
                    ),
                  ),
                ),

                // Top Row — 4 Bento Summary Tiles
                FadeSlideIn(
                  delayMs: 40,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 740;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.scope,
                          tint: c.amber,
                          label: 'Needs Sticker Approval',
                          value: '${state.queueAwaitingApprovalCount}',
                          caption: 'Ready for 1-click check',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.bolt_horizontal_circle,
                          tint: c.accent,
                          label: 'Running / Completed',
                          value:
                              '${state.queueProcessingCount} / ${state.queueCompletedCount}',
                          caption: 'Non-blocking queue',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.circle_grid_hex,
                          tint: c.amber,
                          label: 'Sticker Diameter',
                          value: _stickerCm.toStringAsFixed(1),
                          unit: 'cm',
                          caption: 'Click to edit size',
                          onTap: _openCalibrationModal,
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.tag,
                          tint: c.indigo,
                          label: 'Target Profile',
                          value: linkedTag,
                          caption: 'Click to link animal',
                          onTap: _openCalibrationModal,
                        ),
                      ];
                      if (wide) {
                        return Row(
                          children: [
                            for (var i = 0; i < cards.length; i++) ...[
                              Expanded(child: cards[i]),
                              if (i < cards.length - 1)
                                const SizedBox(width: 14),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: cards[0]),
                              const SizedBox(width: 12),
                              Expanded(child: cards[1]),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: cards[2]),
                              const SizedBox(width: 12),
                              Expanded(child: cards[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),

                // Dataset Quick-Add Strip (always accessible at top so you can click 3-5 cows rapidly!)
                if (state.sampleImages.isNotEmpty) ...[
                  FadeSlideIn(
                    delayMs: 70,
                    child: BentoTile(
                      eyebrow: 'Instant Batch Queue',
                      title:
                          'Unseen Dataset Test Cows (${state.sampleImages.length} available)',
                      subtitle:
                          'Click several cows in a row to queue them all at once and approve their stickers back-to-back!',
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      child: SizedBox(
                        height: 74,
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
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) {
                              final sample = state.sampleImages[idx];
                              return _SampleCowCard(
                                item: sample,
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
                  const SizedBox(height: 18),
                ],

                if (state.errorMessage != null) ...[
                  HigBanner(message: state.errorMessage!),
                  const SizedBox(height: 16),
                ],

                // Asymmetric 8-col Main Stage + 4-col Live Queue Bento Grid
                FadeSlideIn(
                  delayMs: 110,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 880;
                      final stageWidget = _buildActiveStageTile(
                        context,
                        c,
                        state,
                        activeItem,
                      );
                      final queueRail = _buildQueueRailTile(context, c, state);

                      if (!wide) {
                        return Column(
                          children: [
                            stageWidget,
                            const SizedBox(height: 16),
                            queueRail,
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 8, child: stageWidget),
                          const SizedBox(width: 16),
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
    WeighQueueItem? item,
  ) {
    // 1. Upload / Add-Photos Bento Tile
    if (item == null) {
      return BentoTile(
        eyebrow: 'Add to Queue',
        title: 'Upload Cattle Photographs',
        subtitle:
            'Select one or multiple side-view photos at once — each enters the live queue on the right.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: _pickMultiFiles,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: c.tertiaryFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.separator),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: c.cardSolid,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.separator),
                            ),
                            child: Icon(
                              CupertinoIcons.plus_rectangle_on_rectangle,
                              size: 21,
                              color: c.label,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            kIsWeb
                                ? 'Click to select one or multiple cattle photos'
                                : 'Select multiple photos from Gallery or capture with Camera',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.label,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Step 1 sticker detection runs automatically (~0.4s) for every photo added.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: HigButton(
                    label: 'Select Photos (Multi-Upload)',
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
      );
    }

    // 2. Detecting Sticker (~0.4s non-blocking)
    if (item.stage == QueueStage.detectingSticker) {
      return BentoTile(
        eyebrow: 'Step 1 of 2 • Calculating Dimensions',
        title: item.filename,
        subtitle:
            'Segmenting cow silhouette and locating yellow reference sticker (~0.4s)...',
        trailing: const CupertinoActivityIndicator(radius: 10),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                item.imageBytes,
                height: 280,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 14),
            HigButton(
              label: 'Queue Another Photo While Detecting',
              icon: CupertinoIcons.plus,
              secondary: true,
              onPressed: () => state.selectQueueItem(null),
            ),
          ],
        ),
      );
    }

    // 3. Awaiting Sticker Approval (On-the-Fly 1-Click Gate!)
    if (item.stage == QueueStage.awaitingApproval &&
        item.stickerPreview != null) {
      final prev = item.stickerPreview!;
      final st = prev.sticker;
      return BentoTile(
        eyebrow: 'Step 2 of 2 • Verify Sticker Lock',
        title: 'Approve Reference Marker (${item.filename})',
        subtitle:
            'Confirm the green circle outlines your yellow sticker. Approving sends this cow to background estimation and advances immediately to the next queued photo!',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (ctx, cns) {
                final sideBySide = cns.maxWidth >= 560;
                final fullPreview = ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _decodeB64Image(prev.previewPngBase64, height: 270),
                );
                final zoomBox = Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.tertiaryFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.separator),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _decodeB64Image(prev.zoomPngBase64, height: 175),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Diameter: ${st.diameterPx.toStringAsFixed(1)} px',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 13.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Scale: ${st.scaleFactor.toStringAsFixed(2)}× (${item.stickerCm.toStringAsFixed(1)} cm)',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12,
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
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: zoomBox),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: HigButton(
                    label: state.queueAwaitingApprovalCount > 1
                        ? 'Approve & Next Sticker (${state.queueAwaitingApprovalCount - 1} waiting)'
                        : 'Approve & Queue Weight Estimation',
                    icon: CupertinoIcons.checkmark_alt,
                    onPressed: () => state.approveQueueItem(item.id),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HigButton(
                    label: 'Reject',
                    icon: CupertinoIcons.trash,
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

    // 4. Estimating Weight in Background (Never traps user!)
    if (item.stage == QueueStage.estimatingWeight) {
      return BentoTile(
        eyebrow: 'Background Worker Active',
        title: 'Estimating Weight for ${item.filename}...',
        subtitle:
            'Running 9-keypoint pose, Apple Depth Pro 3D point cloud, and LASSO in the background. You do NOT have to wait here — queue or approve more cattle freely!',
        trailing: const CupertinoActivityIndicator(radius: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.stickerPreview != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _decodeB64Image(
                  item.stickerPreview!.previewPngBase64,
                  height: 250,
                ),
              ),
            const SizedBox(height: 16),
            HigButton(
              label: 'Queue / Verify More Cattle Now',
              icon: CupertinoIcons.plus,
              onPressed: () => state.selectQueueItem(null),
            ),
          ],
        ),
      );
    }

    // 5. Completed Queue Item Summary
    if (item.stage == QueueStage.completed && item.result != null) {
      final res = item.result!;
      final delta = item.knownActualKg != null
          ? (res.weightKg - item.knownActualKg!).abs()
          : null;
      return BentoTile(
        eyebrow: 'Estimation Complete',
        title: '${res.weightKg.toStringAsFixed(1)} kg — ${item.filename}',
        subtitle: item.knownActualKg != null
            ? 'Dataset Ground Truth: ${item.knownActualKg!.toStringAsFixed(1)} kg • Abs Error: ±${delta!.toStringAsFixed(1)} kg'
            : 'Model: ${res.modelVersion} • Total inference: ${res.totalLatencyMs} ms',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _decodeB64Image(res.overlayPngBase64, height: 280),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: HigButton(
                    label: 'Open Full Telemetry & Overlay',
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
                const SizedBox(width: 10),
                HigButton(
                  label: 'Add More',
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

    // 6. Failed Item
    return BentoTile(
      eyebrow: 'Detection Issue',
      title: item.filename,
      subtitle: item.errorMessage ?? 'Could not process this image.',
      child: Row(
        children: [
          Expanded(
            child: HigButton(
              label: 'Retry',
              icon: CupertinoIcons.refresh,
              onPressed: () => state.retryQueueItem(item.id),
            ),
          ),
          const SizedBox(width: 10),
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
    );
  }

  Widget _buildQueueRailTile(
    BuildContext context,
    HigColors c,
    AppState state,
  ) {
    final queue = state.weighQueue;
    return BentoTile(
      eyebrow: 'Asynchronous Pipeline',
      title: 'Live Queue (${queue.length})',
      trailing: state.queueCompletedCount > 0
          ? TextButton(
              onPressed: state.clearCompletedQueue,
              child: Text(
                'Clear Done',
                style: TextStyle(color: c.secondaryLabel, fontSize: 12),
              ),
            )
          : null,
      child: queue.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  Icon(
                    CupertinoIcons.tray,
                    size: 28,
                    color: c.tertiaryLabel,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Queue is empty.\nClick any sample cow above or upload multiple photos to start.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 12.8,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < queue.length; i++) ...[
                  _QueueItemCard(
                    item: queue[i],
                    selected: state.activeQueueItemId == queue[i].id,
                    onTap: () => state.selectQueueItem(queue[i].id),
                    onRemove: () => state.removeQueueItem(queue[i].id),
                  ),
                  if (i < queue.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }
}

class _QueueItemCard extends StatelessWidget {
  const _QueueItemCard({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onRemove,
  });

  final WeighQueueItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final (String statusText, Color badgeColor, bool spinning) =
        switch (item.stage) {
          QueueStage.detectingSticker => ('Detecting disc...', c.secondaryLabel, true),
          QueueStage.awaitingApproval => ('Verify Sticker', c.amber, false),
          QueueStage.estimatingWeight => ('Estimating kg...', c.accent, true),
          QueueStage.completed => (
            '${item.result?.weightKg.toStringAsFixed(1) ?? "—"} kg ✓',
            c.label,
            false,
          ),
          QueueStage.failed => ('Failed', c.red, false),
        };

    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: selected
                ? (c.isDark ? Colors.white12 : const Color(0xFFE8ECF4))
                : c.tertiaryFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? (c.isDark ? Colors.white38 : const Color(0xFF94A3B8))
                  : c.separator,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  item.imageBytes,
                  width: 46,
                  height: 46,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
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
                        fontSize: 12.5,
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
                            statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 11.5,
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
                  size: 13,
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
    required this.imageUrl,
    this.onTap,
  });

  final SampleImageItem item;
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
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 220,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.tertiaryFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered
                  ? (c.isDark ? Colors.white30 : const Color(0xFF94A3B8))
                  : c.separator,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.imageUrl,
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
                      widget.item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.label,
                        fontSize: 11.8,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '+ Add to queue',
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 11,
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

class _PresetChip extends StatelessWidget {
  const _PresetChip({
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
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (c.isDark ? Colors.white : const Color(0xFF0B0F19))
                : c.tertiaryFill,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: c.separator),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? (c.isDark ? const Color(0xFF090A0F) : Colors.white)
                  : c.label,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
