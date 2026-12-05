import 'dart:convert';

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
        _stickerPreview = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select image: $e')),
      );
    }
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
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            result: result,
            originalBytes: _imageBytes,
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

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 44),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HigPageHeader(
                      title: _stickerPreview == null
                          ? 'Weigh Cattle'
                          : 'Verify Reference Sticker',
                      subtitle: _stickerPreview == null
                          ? 'Step 1 of 2 — Upload or capture a side-view photo with the circular sticker visible.'
                          : 'Step 2 of 2 — Confirm the green ring locked accurately onto your yellow sticker before predicting.',
                    ),
                    if (state.errorMessage != null) ...[
                      HigBanner(message: state.errorMessage!),
                      const SizedBox(height: 16),
                    ],
                    if (_stickerPreview != null)
                      _buildApprovalStep(context, c, state)
                    else
                      _buildUploadStep(context, c, state, safeAnimalId),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (state.isLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.32),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: HigLoadingCard(
                  title: state.loadingLabel ?? 'Calculating dimensions...',
                  subtitle: state.loadingLabel == 'Estimating cattle weight...'
                      ? 'Running anatomical pose, 3D depth cloud, and regression...'
                      : 'Segmenting cattle silhouette and locating yellow reference sticker...',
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HigSection(
          header: 'Measurement Setup',
          padding: const EdgeInsets.all(16),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int?>(
                  initialValue: safeAnimalId,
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _stickerCmCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Reference Sticker Diameter (cm)',
                          prefixIcon: Icon(CupertinoIcons.circle, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _PresetChip(
                      label: '10.0 cm Field',
                      onTap: () => setState(() => _stickerCmCtrl.text = '10.0'),
                    ),
                    const SizedBox(width: 6),
                    _PresetChip(
                      label: '4.4 cm Dataset',
                      onTap: () => setState(() => _stickerCmCtrl.text = '4.4'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        HigSection(
          header: 'Side-View Photograph',
          padding: const EdgeInsets.all(18),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 260, maxHeight: 380),
                  decoration: BoxDecoration(
                    color: c.tertiaryFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.separator),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _imageBytes != null
                      ? Image.memory(_imageBytes!, fit: BoxFit.contain)
                      : Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.photo_on_rectangle,
                                  size: 44,
                                  color: c.secondaryLabel,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  kIsWeb
                                      ? 'Choose a cattle side-view photo from your computer'
                                      : 'Capture with Camera or select from Gallery',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Whole animal in frame • Yellow reference sticker facing camera',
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: HigButton(
                        label: kIsWeb ? 'Upload Photo' : 'Gallery / File',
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
                        label: 'Camera',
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (ctx, constraints) {
            final sideBySide = constraints.maxWidth >= 640;
            final fullCard = HigSection(
              header: 'Detected Cattle & Green Sticker Ring',
              padding: const EdgeInsets.all(12),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _decodeB64Image(prev.previewPngBase64, height: 320),
                ),
              ],
            );
            final zoomCard = HigSection(
              header: 'Zoomed Sticker Lock',
              padding: const EdgeInsets.all(14),
              children: [
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _decodeB64Image(prev.zoomPngBase64, height: 190),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Diameter: ${st.diameterPx.toStringAsFixed(1)} px',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Scale factor: ${st.scaleFactor.toStringAsFixed(2)}× (${_effectiveStickerCm.toStringAsFixed(1)} cm)',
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
                const SizedBox(width: 16),
                Expanded(flex: 2, child: zoomCard),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        HigSection(
          padding: const EdgeInsets.all(18),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.checkmark_seal_fill,
                      color: c.amber,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Did the green circle outline the yellow reference sticker accurately?',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Weight prediction only runs after you approve the sticker lock, preventing mis-scaled predictions.',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.5),
                ),
                const SizedBox(height: 18),
                HigButton(
                  label: 'Approve Sticker & Predict Weight',
                  icon: CupertinoIcons.checkmark_circle_fill,
                  onPressed: state.isLoading ? null : _approveAndPredict,
                ),
                const SizedBox(height: 10),
                HigButton(
                  label: 'Reject & Choose Another Photo',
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

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: c.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: c.accent,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
