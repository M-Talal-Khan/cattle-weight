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
                      'Configure the physical reference marker diameter and optional herd profile for this scan.',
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
      _stickerCm = item.suggestedStickerCm;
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
      stickerCmOverride: _stickerCm,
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
      stickerCmOverride: _stickerCm,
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
          padding: const EdgeInsets.fromLTRB(26, 26, 26, 44),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeSlideIn(
                      child: HigPageHeader(
                        title: _stickerPreview == null
                            ? 'Weigh Cattle'
                            : 'Verify Reference Marker',
                        subtitle: _stickerPreview == null
                            ? 'Select a side-view cattle photograph or pick an unseen test cow below.'
                            : 'Confirm the detected ring outlines your yellow sticker before running weight inference.',
                        trailing: HigButton(
                          label: 'Configure Calibration',
                          icon: CupertinoIcons.slider_horizontal_3,
                          secondary: true,
                          expand: false,
                          onPressed: _openCalibrationModal,
                        ),
                      ),
                    ),
                    // Summary Cards Row — clicking Marker or Profile opens the calibration modal!
                    FadeSlideIn(
                      delayMs: 50,
                      child: LayoutBuilder(
                        builder: (ctx, constraints) {
                          final wide = constraints.maxWidth >= 720;
                          final cards = [
                            HigStatCard(
                              icon: CupertinoIcons.layers_alt_fill,
                              tint: c.accent,
                              label: 'Workflow Stage',
                              value: _stickerPreview == null
                                  ? '1 / 2'
                                  : '2 / 2',
                              caption: _stickerPreview == null
                                  ? 'Detect reference disc'
                                  : 'Approve & predict kg',
                            ),
                            HigStatCard(
                              icon: CupertinoIcons.circle_grid_hex_fill,
                              tint: c.amber,
                              label: 'Sticker Diameter',
                              value: _stickerCm.toStringAsFixed(1),
                              unit: 'cm',
                              caption: 'Click to change size',
                              onTap: _openCalibrationModal,
                            ),
                            HigStatCard(
                              icon: CupertinoIcons.tag_fill,
                              tint: c.indigo,
                              label: 'Target Profile',
                              value: linkedTag,
                              caption: 'Click to link animal',
                              onTap: _openCalibrationModal,
                            ),
                            HigStatCard(
                              icon: CupertinoIcons.bolt_fill,
                              tint: c.cyan,
                              label: 'Inference Mode',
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
                    const SizedBox(height: 20),
                    if (state.errorMessage != null) ...[
                      HigBanner(message: state.errorMessage!),
                      const SizedBox(height: 16),
                    ],
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: _stickerPreview != null
                          ? _buildApprovalStep(context, c, state)
                          : _buildUploadStep(context, c, state),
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
              color: Colors.black.withValues(alpha: 0.50),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 350),
                child: HigLoadingCard(
                  title: state.loadingLabel ?? 'Calculating dimensions...',
                  subtitle: state.loadingLabel == 'Estimating cattle weight...'
                      ? 'Running 9-keypoint pose, 3D Depth Pro cloud, and LASSO regression...'
                      : 'Segmenting cattle silhouette and locating circular reference marker...',
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUploadStep(BuildContext context, HigColors c, AppState state) {
    return Column(
      key: const ValueKey('upload-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.sampleImages.isNotEmpty) ...[
          HigSection(
            header:
                'Unseen Dataset Test Cows (${state.sampleImages.length} available — drag to scroll)',
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            children: [
              SizedBox(
                height: 76,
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
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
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
          const SizedBox(height: 20),
        ],
        HigSection(
          header: 'Side-View Photograph',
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
                        minHeight: 280,
                        maxHeight: 410,
                      ),
                      decoration: BoxDecoration(
                        color: c.tertiaryFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.separator, width: 1.0),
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
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: c.cardSolid,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: c.separator),
                                      ),
                                      child: Icon(
                                        CupertinoIcons.arrow_up_doc,
                                        size: 22,
                                        color: c.label,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      kIsWeb
                                          ? 'Click to select a side-view cattle photo'
                                          : 'Select from Gallery or capture with Camera',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: c.label,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'JPEG, PNG, or WebP • Full side profile • Circular yellow marker visible on flank',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: c.secondaryLabel,
                                        fontSize: 12.8,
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
                        icon: CupertinoIcons.folder,
                        secondary: true,
                        onPressed: state.isLoading
                            ? null
                            : () => _pick(ImageSource.gallery),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: HigButton(
                        label: 'Camera',
                        icon: CupertinoIcons.camera,
                        secondary: true,
                        onPressed: state.isLoading
                            ? null
                            : () => _pick(ImageSource.camera),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                HigButton(
                  label: 'Detect Sticker & Calculate Dimensions',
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
                      'Diameter: ${st.diameterPx.toStringAsFixed(1)} px',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Scale factor: ${st.scaleFactor.toStringAsFixed(2)}× (${_stickerCm.toStringAsFixed(1)} cm)',
                      style: TextStyle(color: c.secondaryLabel, fontSize: 12.8),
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
        const SizedBox(height: 20),
        HigSection(
          padding: const EdgeInsets.all(20),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Did the green ring outline your yellow reference sticker accurately?',
                  style: TextStyle(
                    color: c.label,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Weight prediction runs only after you confirm the reference disc, preventing mis-scaled predictions.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.2,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                HigButton(
                  label: 'Approve Marker & Estimate Weight',
                  icon: CupertinoIcons.checkmark_alt,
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
          duration: const Duration(milliseconds: 160),
          width: 225,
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
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 56,
                    height: 56,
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
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Test →',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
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
