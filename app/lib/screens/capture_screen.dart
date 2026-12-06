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
  late final TextEditingController _stickerCmCtrl;

  Uint8List? _imageBytes;
  String? _filename;
  double? _knownActualKg;
  int? _selectedAnimalId;
  StickerPreviewResult? _stickerPreview;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _selectedAnimalId = widget.preselectedAnimalId;
    _stickerCmCtrl = TextEditingController(
      text: state.stickerDiameterCm.toStringAsFixed(1),
    );
  }

  @override
  void didUpdateWidget(covariant CaptureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.preselectedAnimalId != null &&
        widget.preselectedAnimalId != oldWidget.preselectedAnimalId) {
      setState(() => _selectedAnimalId = widget.preselectedAnimalId);
    }
  }

  @override
  void dispose() {
    _stickerCmCtrl.dispose();
    super.dispose();
  }

  double get _effectiveStickerCm {
    final parsed = double.tryParse(_stickerCmCtrl.text.trim());
    if (parsed != null && parsed >= 2.0 && parsed <= 30.0) {
      return parsed;
    }
    return context.read<AppState>().stickerDiameterCm;
  }

  Future<void> _pick(ImageSource source) async {
    final state = context.read<AppState>();
    state.clearError();
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _filename = picked.name.isNotEmpty ? picked.name : 'cattle.jpg';
        _knownActualKg = null;
        _stickerPreview = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select image: $e')),
      );
    }
  }

  Future<void> _selectSample(SampleImageItem item) async {
    final state = context.read<AppState>();
    final bytes = await state.downloadSampleBytes(item.filename);
    if (bytes == null || !mounted) return;
    setState(() {
      _imageBytes = bytes;
      _filename = item.filename;
      _knownActualKg = item.actualKg;
      _stickerCmCtrl.text = item.suggestedStickerCm.toStringAsFixed(1);
      _stickerPreview = null;
    });
    await _runStickerPreview();
  }

  Future<void> _runStickerPreview() async {
    if (_imageBytes == null || _filename == null) return;
    final state = context.read<AppState>();
    final preview = await state.previewSticker(
      imageBytes: _imageBytes!,
      filename: _filename!,
      stickerCmOverride: _effectiveStickerCm,
    );
    if (preview != null && mounted) {
      setState(() => _stickerPreview = preview);
    }
  }

  Future<void> _approveAndPredict() async {
    if (_imageBytes == null || _filename == null || _stickerPreview == null) {
      return;
    }
    final state = context.read<AppState>();
    final result = await state.predictApproved(
      imageBytes: _imageBytes!,
      filename: _filename!,
      approvedSticker: _stickerPreview!.sticker,
      stickerCmOverride: _effectiveStickerCm,
      animalId: _selectedAnimalId,
    );
    if (result != null && mounted) {
      if (_knownActualKg != null && result.measurementId != null) {
        await state.saveActualWeight(
          measurementId: result.measurementId!,
          actualKg: _knownActualKg!,
        );
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            result: result,
            originalBytes: _imageBytes,
            initialActualKg: _knownActualKg,
          ),
        ),
      );
      if (mounted) {
        setState(() => _stickerPreview = null);
      }
    }
  }

  void _resetSelection() {
    context.read<AppState>().clearError();
    setState(() {
      _stickerPreview = null;
      _imageBytes = null;
      _filename = null;
      _knownActualKg = null;
    });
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

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(26, 28, 26, 48),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeSlideIn(
                      child: HigPageHeader(
                        eyebrow: _stickerPreview == null
                            ? 'Step 1 of 2 • Capture & Calibrate'
                            : 'Step 2 of 2 • Human-in-the-Loop Verification',
                        title: _stickerPreview == null
                            ? 'AI Weighing Studio'
                            : 'Verify Reference Marker',
                        subtitle: _stickerPreview == null
                            ? 'Upload a side-view cattle photo, capture with camera, or click a built-in demo cow below.'
                            : 'Confirm the detected ring outlines your yellow reference sticker before running full weight inference.',
                      ),
                    ),
                    // Summary Cards Row on Weigh Page
                    FadeSlideIn(
                      delayMs: 60,
                      child: LayoutBuilder(
                        builder: (ctx, constraints) {
                          final wide = constraints.maxWidth >= 740;
                          final cards = [
                            HigStatCard(
                              icon: CupertinoIcons.layers_alt_fill,
                              tint: c.accent,
                              label: 'Workflow Stage',
                              value: _stickerPreview == null
                                  ? '1 / 2'
                                  : '2 / 2',
                              caption: _stickerPreview == null
                                  ? 'Upload & detect disc'
                                  : 'Approve & predict kg',
                            ),
                            HigStatCard(
                              icon: CupertinoIcons.circle_grid_hex_fill,
                              tint: c.amber,
                              label: 'Sticker Diameter',
                              value: _effectiveStickerCm.toStringAsFixed(1),
                              unit: 'cm',
                              caption: 'Physical ruler scale',
                            ),
                            HigStatCard(
                              icon: CupertinoIcons.tag_fill,
                              tint: c.indigo,
                              label: 'Target Profile',
                              value: linkedTag,
                              caption: safeAnimalId != null
                                  ? 'Saves to herd history'
                                  : 'Standalone scan',
                            ),
                            HigStatCard(
                              icon: CupertinoIcons.sparkles,
                              tint: c.cyan,
                              label: 'Pipeline Engine',
                              value: state.inferenceMode == 'real_models'
                                  ? 'Live AI'
                                  : 'Stub',
                              caption: 'Seg + Pose + DepthPro',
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
                    const SizedBox(height: 22),
                    if (state.errorMessage != null) ...[
                      HigBanner(message: state.errorMessage!),
                      const SizedBox(height: 18),
                    ],
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _stickerPreview != null
                          ? _buildApprovalStep(context, c, state)
                          : _buildUploadStep(context, c, state, safeAnimalId),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (state.isLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.55),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: HigLoadingCard(
                  title: state.loadingLabel ?? 'Calculating dimensions...',
                  subtitle: state.loadingLabel == 'Estimating cattle weight...'
                      ? 'Running 9-keypoint pose, Apple Depth Pro 3D point cloud, and LASSO regression...'
                      : 'Segmenting cattle silhouette and locking onto your circular reference marker...',
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUploadStep(
    BuildContext context,
    HigColors c,
    AppState state,
    int? safeAnimalId,
  ) {
    return Column(
      key: const ValueKey('upload-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.sampleImages.isNotEmpty) ...[
          HigSection(
            header:
                'Unseen Dataset Test Cows (${state.sampleImages.length} available — scroll & click to test)',
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            footer:
                'Click any test cow to load it with its ground-truth kg and run Step 1 ("Calculating dimensions...") automatically.',
            children: [
              SizedBox(
                height: 82,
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
                      final item = state.sampleImages[idx];
                      return _SampleCowCard(
                        item: item,
                        imageUrl:
                            '${state.serverUrl}/api/v1/samples/${item.filename}',
                        onTap: state.isLoading
                            ? null
                            : () => _selectSample(item),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
        ],
        HigSection(
          header: 'Calibration & Herd Parameters',
          padding: const EdgeInsets.all(18),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int?>(
                  initialValue: safeAnimalId,
                  dropdownColor: c.cardSolid,
                  decoration: const InputDecoration(
                    labelText: 'Link to Registered Animal',
                    prefixIcon: Icon(CupertinoIcons.tag, size: 18),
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
                  onChanged: (v) => setState(() => _selectedAnimalId = v),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      child: TextField(
                        controller: _stickerCmCtrl,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Reference Sticker Diameter (cm)',
                          prefixIcon: Icon(CupertinoIcons.circle, size: 18),
                        ),
                      ),
                    ),
                    _PresetChip(
                      label: '10.0 cm Field Disc',
                      selected: _stickerCmCtrl.text.trim() == '10.0',
                      onTap: () => setState(() => _stickerCmCtrl.text = '10.0'),
                    ),
                    _PresetChip(
                      label: '4.4 cm Dataset',
                      selected: _stickerCmCtrl.text.trim() == '4.4',
                      onTap: () => setState(() => _stickerCmCtrl.text = '4.4'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 22),
        HigSection(
          header: 'Cattle Side-View Photograph',
          glowColor: c.accent,
          padding: const EdgeInsets.all(20),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: state.isLoading
                      ? null
                      : () => _pick(ImageSource.gallery),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 270,
                        maxHeight: 400,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            c.accent.withValues(alpha: 0.08),
                            c.indigo.withValues(alpha: 0.04),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: c.accent.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _imageBytes != null
                          ? Image.memory(_imageBytes!, fit: BoxFit.contain)
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        gradient: c.primaryGradient,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: c.accent.withValues(
                                              alpha: 0.35,
                                            ),
                                            blurRadius: 18,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        CupertinoIcons.cloud_upload_fill,
                                        size: 28,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      kIsWeb
                                          ? 'Click to select a side-view cattle photo from your laptop'
                                          : 'Tap to choose from Gallery or capture with Camera',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: c.label,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'JPEG / PNG / WebP • Full side profile • Circular yellow marker visible on flank',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: c.secondaryLabel,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: HigButton(
                        label: kIsWeb ? 'Browse Files' : 'Gallery / File',
                        icon: CupertinoIcons.folder_fill,
                        secondary: true,
                        onPressed: state.isLoading
                            ? null
                            : () => _pick(ImageSource.gallery),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: HigButton(
                        label: 'Camera Capture',
                        icon: CupertinoIcons.camera_fill,
                        secondary: true,
                        onPressed: state.isLoading
                            ? null
                            : () => _pick(ImageSource.camera),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                HigButton(
                  label: 'Detect Reference Sticker & Calculate Dimensions',
                  icon: CupertinoIcons.scope,
                  onPressed: (_imageBytes == null || state.isLoading)
                      ? null
                      : _runStickerPreview,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildApprovalStep(
    BuildContext context,
    HigColors c,
    AppState state,
  ) {
    final prev = _stickerPreview!;
    final st = prev.sticker;

    return Column(
      key: const ValueKey('approval-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (ctx, constraints) {
            final sideBySide = constraints.maxWidth >= 680;
            final fullCard = HigSection(
              header: 'Segmented Cattle & Detected Marker Ring',
              glowColor: c.cyan,
              padding: const EdgeInsets.all(14),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _decodeB64Image(prev.previewPngBase64, height: 340),
                ),
              ],
            );
            final zoomCard = HigSection(
              header: 'Zoomed Sticker Inspection',
              glowColor: c.amber,
              padding: const EdgeInsets.all(16),
              children: [
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _decodeB64Image(prev.zoomPngBase64, height: 205),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Detected Diameter: ${st.diameterPx.toStringAsFixed(1)} px',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Scale factor: ${st.scaleFactor.toStringAsFixed(2)}× (${_effectiveStickerCm.toStringAsFixed(1)} cm disc)',
                      style: TextStyle(color: c.secondaryLabel, fontSize: 13),
                    ),
                  ],
                ),
              ],
            );

            if (!sideBySide) {
              return Column(
                children: [
                  fullCard,
                  const SizedBox(height: 16),
                  zoomCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: fullCard),
                const SizedBox(width: 18),
                Expanded(flex: 2, child: zoomCard),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        HigSection(
          glowColor: c.accent,
          padding: const EdgeInsets.all(22),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.sparkles, color: c.amber, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Confirm Sticker Lock Before Predicting Weight',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'If the ring cleanly outlines your yellow sticker in the zoomed view above, click Approve to run 9-keypoint pose + 3D Depth Pro + LASSO weight estimation.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.8,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                HigButton(
                  label: 'Approve Marker & Estimate Weight (kg)',
                  icon: CupertinoIcons.checkmark_seal_fill,
                  onPressed: state.isLoading ? null : _approveAndPredict,
                ),
                const SizedBox(height: 10),
                HigButton(
                  label: 'Reject & Pick Another Photo',
                  icon: CupertinoIcons.arrow_counterclockwise,
                  secondary: true,
                  destructive: true,
                  onPressed: state.isLoading ? null : _resetSelection,
                ),
              ],
            ),
          ],
        ),
      ],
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
          duration: const Duration(milliseconds: 180),
          width: 240,
          padding: const EdgeInsets.all(10),
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          decoration: BoxDecoration(
            color: c.tertiaryFill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered ? c.cyan : c.separator,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.network(
                  widget.imageUrl,
                  width: 58,
                  height: 58,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 58,
                    height: 58,
                    color: c.cardSolid,
                    child: Icon(CupertinoIcons.photo, color: c.cyan),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.label,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Click to run live →',
                      style: TextStyle(
                        color: c.cyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? (c.isDark ? Colors.white : const Color(0xFF0B0F19))
                : c.tertiaryFill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: c.separator),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? (c.isDark ? const Color(0xFF090A0F) : Colors.white)
                  : c.label,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
