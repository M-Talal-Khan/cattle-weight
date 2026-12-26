import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/prediction.dart';
import '../theme/apple_hig.dart';

const double _kBackendMaxInferWidth = 1280.0;

class ManualStickerCoords {
  const ManualStickerCoords({
    required this.centerX,
    required this.centerY,
    required this.radiusPx,
  });

  final double centerX;
  final double centerY;
  final double radiusPx;
}

Future<ui.Image> _decodeUiImage(Uint8List bytes) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromList(bytes, completer.complete);
  return completer.future;
}

(double, double) _computeBackendInferSize(ui.Image img) {
  final rawW = img.width.toDouble();
  final rawH = img.height.toDouble();
  if (rawW > _kBackendMaxInferWidth) {
    final scale = _kBackendMaxInferWidth / rawW;
    return (
      _kBackendMaxInferWidth,
      math.max(1.0, (rawH * scale).roundToDouble()),
    );
  }
  return (rawW, rawH);
}

/// Renders the cow photo with the true geometric green sticker circle overlaid
/// in backend 1280-px coordinate space (used when a user manually adjusted the circle).
class ManualStickerOverlayPreview extends StatefulWidget {
  const ManualStickerOverlayPreview({
    super.key,
    required this.imageBytes,
    required this.centerX,
    required this.centerY,
    required this.radiusPx,
    this.height = 230,
    this.zoomCrop = false,
  });

  final Uint8List imageBytes;
  final double centerX;
  final double centerY;
  final double radiusPx;
  final double height;
  final bool zoomCrop;

  @override
  State<ManualStickerOverlayPreview> createState() =>
      _ManualStickerOverlayPreviewState();
}

class _ManualStickerOverlayPreviewState
    extends State<ManualStickerOverlayPreview> {
  ui.Image? _decoded;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ManualStickerOverlayPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.imageBytes, widget.imageBytes)) {
      _load();
    }
  }

  Future<void> _load() async {
    final img = await _decodeUiImage(widget.imageBytes);
    if (mounted) {
      setState(() => _decoded = img);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _decoded;
    if (img == null) {
      return SizedBox(
        height: widget.height,
        child: const Center(child: CupertinoActivityIndicator()),
      );
    }
    final (inferW, inferH) = _computeBackendInferSize(img);
    return SizedBox(
      height: widget.height,
      width: widget.zoomCrop ? widget.height : double.infinity,
      child: CustomPaint(
        painter: widget.zoomCrop
            ? _ZoomLoupePainter(
                image: img,
                inferW: inferW,
                inferH: inferH,
                cx: widget.centerX,
                cy: widget.centerY,
                r: widget.radiusPx,
              )
            : _ZoomableCircleCanvasPainter(
                image: img,
                inferW: inferW,
                inferH: inferH,
                cx: widget.centerX,
                cy: widget.centerY,
                r: widget.radiusPx,
                viewCx: inferW * 0.5,
                viewCy: inferH * 0.5,
                zoom: 1.0,
                showResizeHandle: false,
              ),
      ),
    );
  }
}

/// Optional interactive dialog for adjusting the yellow sticker ring by hand.
/// Includes:
/// - Explicit accuracy caution warning (cubic $s^3$ scale sensitivity: only adjust
///   when auto-detection is obviously too small, too large, or off the sticker).
/// - Full `1×`–`14×` interactive zoom on both Chrome Web (mouse wheel, trackpad
///   pinch, `Fit 1×` / `5×` / `10×` / `−` / `+` / zoom slider) and Android App
///   (two-finger pinch-zoom + pan + automatic close-up focus on the sticker).
/// - Direct rim-drag resize handle, `Move Circle` vs `Pan Photo` toggle, fine
///   sub-pixel (`0.5 px`) nudge controls, and dashed ghost comparison against the
///   auto-detected ring.
Future<ManualStickerCoords?> showManualStickerCircleDialog(
  BuildContext context, {
  required WeighQueueItem item,
  VoidCallback? onResetToAuto,
}) async {
  final uiImage = await _decodeUiImage(item.imageBytes);
  if (!context.mounted) return null;

  return showDialog<ManualStickerCoords?>(
    context: context,
    builder: (ctx) => _ManualStickerEditorDialog(
      item: item,
      uiImage: uiImage,
      onResetToAuto: onResetToAuto,
    ),
  );
}

enum _DragInteractionMode { moveCircle, panPhoto }

enum _ActivePointerDrag { none, moveCenter, resizeRim, panView }

class _ManualStickerEditorDialog extends StatefulWidget {
  const _ManualStickerEditorDialog({
    required this.item,
    required this.uiImage,
    this.onResetToAuto,
  });

  final WeighQueueItem item;
  final ui.Image uiImage;
  final VoidCallback? onResetToAuto;

  @override
  State<_ManualStickerEditorDialog> createState() =>
      _ManualStickerEditorDialogState();
}

class _ManualStickerEditorDialogState
    extends State<_ManualStickerEditorDialog> {
  static const double _minZoom = 1.0;
  static const double _maxZoom = 14.0;

  late final double _inferW;
  late final double _inferH;
  late final double _minR;
  late final double _maxR;
  late final StickerPreviewInfo? _autoSticker;

  late double _cx;
  late double _cy;
  late double _r;

  // Camera state in backend infer-pixel coordinates (`1.0x` = fit whole cow)
  late double _viewCx;
  late double _viewCy;
  late double _zoom;

  _DragInteractionMode _mode = _DragInteractionMode.moveCircle;
  _ActivePointerDrag _activeDrag = _ActivePointerDrag.none;
  double _scaleStartZoom = 1.0;
  Offset _lastFocalLocal = Offset.zero;
  bool _showRules = false;
  int _canvasPointers = 0;

  @override
  void initState() {
    super.initState();
    final (iw, ih) = _computeBackendInferSize(widget.uiImage);
    _inferW = iw;
    _inferH = ih;
    _autoSticker = widget.item.stickerPreview?.sticker;

    _minR = 4.0;
    _maxR = (math.min(_inferW, _inferH) * 0.30).clamp(40.0, 260.0);

    final hasExisting =
        widget.item.hasManualSticker ||
        (_autoSticker != null && _autoSticker.found);

    _cx =
        widget.item.manualCenterX ??
        _autoSticker?.centerX ??
        (_inferW * 0.50);
    _cy =
        widget.item.manualCenterY ??
        _autoSticker?.centerY ??
        (_inferH * 0.48);
    _r =
        (widget.item.manualRadiusPx ??
                _autoSticker?.radiusPx ??
                (math.min(_inferW, _inferH) * 0.055))
            .clamp(_minR, _maxR);

    // Open ALREADY zoomed in on the sticker when one exists so the user can
    // immediately see every sticker edge pixel on both Chrome and Android!
    if (hasExisting) {
      _zoom = _idealStickerZoom(_r);
      _viewCx = _cx;
      _viewCy = _cy;
    } else {
      _zoom = 1.0;
      _viewCx = _inferW * 0.5;
      _viewCy = _inferH * 0.5;
    }
    _clampAll();
  }

  double _idealStickerZoom(double radiusPx) {
    // Target sticker diameter occupying ~28% of the shortest image dimension
    final shortSide = math.min(_inferW, _inferH);
    final ideal = (shortSide * 0.28) / math.max(8.0, radiusPx * 2.0);
    return ideal.clamp(3.2, 9.5);
  }

  void _clampAll() {
    _cx = _cx.clamp(0.0, math.max(0.0, _inferW));
    _cy = _cy.clamp(0.0, math.max(0.0, _inferH));
    _r = _r.clamp(_minR, _maxR);
    _zoom = _zoom.clamp(_minZoom, _maxZoom);

    if (_zoom <= 1.01) {
      _viewCx = _inferW * 0.5;
      _viewCy = _inferH * 0.5;
    } else {
      final halfVisW = (_inferW / _zoom) * 0.5;
      final halfVisH = (_inferH / _zoom) * 0.5;
      final minVx = math.min(_inferW * 0.5, halfVisW * 0.5);
      final maxVx = math.max(minVx, _inferW - halfVisW * 0.5);
      final minVy = math.min(_inferH * 0.5, halfVisH * 0.5);
      final maxVy = math.max(minVy, _inferH - halfVisH * 0.5);
      _viewCx = _viewCx.clamp(minVx, maxVx);
      _viewCy = _viewCy.clamp(minVy, maxVy);
    }
  }

  void _focusOnCircle({double? targetZoom}) {
    setState(() {
      _zoom = (targetZoom ?? _idealStickerZoom(_r)).clamp(_minZoom, _maxZoom);
      _viewCx = _cx;
      _viewCy = _cy;
      _clampAll();
    });
  }

  void _setZoomCenteredOnSticker(double nextZoom) {
    setState(() {
      _zoom = nextZoom.clamp(_minZoom, _maxZoom);
      if (_zoom > 1.05) {
        // Keep the sticker comfortably anchored in view while zooming with buttons/slider
        _viewCx = _cx;
        _viewCy = _cy;
      }
      _clampAll();
    });
  }

  /// Converts a local widget position inside `canvasSize` to backend infer `(x, y)`.
  Offset _screenToInfer(Offset local, Size canvasSize) {
    final baseScale = math.min(
      canvasSize.width / _inferW,
      canvasSize.height / _inferH,
    );
    final effScale = baseScale * _zoom;
    final ix = _viewCx + (local.dx - canvasSize.width * 0.5) / effScale;
    final iy = _viewCy + (local.dy - canvasSize.height * 0.5) / effScale;
    return Offset(ix, iy);
  }

  /// Converts backend infer `(x, y)` to local widget coordinates inside `canvasSize`.
  Offset _inferToScreen(double ix, double iy, Size canvasSize) {
    final baseScale = math.min(
      canvasSize.width / _inferW,
      canvasSize.height / _inferH,
    );
    final effScale = baseScale * _zoom;
    return Offset(
      canvasSize.width * 0.5 + (ix - _viewCx) * effScale,
      canvasSize.height * 0.5 + (iy - _viewCy) * effScale,
    );
  }

  void _handleMouseWheel(PointerScrollEvent event, Size canvasSize) {
    final factor = event.scrollDelta.dy < 0 ? 1.18 : (1.0 / 1.18);
    final beforeInfer = _screenToInfer(event.localPosition, canvasSize);
    setState(() {
      _zoom = (_zoom * factor).clamp(_minZoom, _maxZoom);
      final baseScale = math.min(
        canvasSize.width / _inferW,
        canvasSize.height / _inferH,
      );
      final effScale = baseScale * _zoom;
      // Anchor zoom right under the mouse pointer!
      _viewCx =
          beforeInfer.dx -
          (event.localPosition.dx - canvasSize.width * 0.5) / effScale;
      _viewCy =
          beforeInfer.dy -
          (event.localPosition.dy - canvasSize.height * 0.5) / effScale;
      _clampAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final mq = MediaQuery.sizeOf(context);
    final isNarrow = mq.width < 660;

    final hasAuto = _autoSticker != null && _autoSticker.found;
    final autoR = hasAuto ? _autoSticker.radiusPx : null;
    final radiusDiffPct = (autoR != null && autoR > 0)
        ? ((_r - autoR) / autoR) * 100.0
        : 0.0;
    // Cubic volume/weight sensitivity approximation: (r_auto / r)^2.4 - 1
    final weightShiftPct = (autoR != null && autoR > 0 && _r > 0)
        ? (math.pow(autoR / _r, 2.4) - 1.0) * 100.0
        : 0.0;
    final bigDrift = hasAuto && radiusDiffPct.abs() >= 6.0;

    final stepPx = _zoom >= 5.0 ? 0.25 : 0.5;

    Widget buildInteractiveViewport({required double height}) {
      return SizedBox(
        height: height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (ctx, boxCns) {
            final w = boxCns.maxWidth;
            final h = boxCns.maxHeight;
          final canvasSize = Size(w, h);
          final baseScale = math.min(w / _inferW, h / _inferH);
          final effScale = baseScale * _zoom;

          return Listener(
            onPointerDown: (_) {
              if (_canvasPointers == 0) {
                setState(() => _canvasPointers = 1);
              } else {
                _canvasPointers++;
              }
            },
            onPointerUp: (_) {
              _canvasPointers = math.max(0, _canvasPointers - 1);
              if (_canvasPointers == 0) setState(() {});
            },
            onPointerCancel: (_) {
              _canvasPointers = 0;
              setState(() {});
            },
            onPointerSignal: (sig) {
              if (sig is PointerScrollEvent) {
                GestureBinding.instance.pointerSignalResolver.register(sig, (
                  PointerSignalEvent event,
                ) {
                  if (event is PointerScrollEvent && mounted) {
                    _handleMouseWheel(event, canvasSize);
                  }
                });
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTapDown: (d) {
                final pt = _screenToInfer(d.localPosition, canvasSize);
                setState(() {
                  if (_zoom < 3.5) {
                    _zoom = _idealStickerZoom(_r);
                    _viewCx = pt.dx.clamp(0.0, _inferW);
                    _viewCy = pt.dy.clamp(0.0, _inferH);
                  } else {
                    _zoom = 1.0;
                  }
                  _clampAll();
                });
              },
              onTapUp: (d) {
                if (_mode == _DragInteractionMode.panPhoto) return;
                // Don't jump center if tapping right on the rim resize handle
                final handleScreen = _inferToScreen(
                  _cx + _r,
                  _cy,
                  canvasSize,
                );
                if ((d.localPosition - handleScreen).distance < 24.0) return;

                final pt = _screenToInfer(d.localPosition, canvasSize);
                if (pt.dx >= 0 &&
                    pt.dx <= _inferW &&
                    pt.dy >= 0 &&
                    pt.dy <= _inferH) {
                  setState(() {
                    _cx = pt.dx;
                    _cy = pt.dy;
                    _clampAll();
                  });
                }
              },
              onScaleStart: (d) {
                _scaleStartZoom = _zoom;
                _lastFocalLocal = d.localFocalPoint;

                if (d.pointerCount >= 2 ||
                    _mode == _DragInteractionMode.panPhoto) {
                  _activeDrag = _ActivePointerDrag.panView;
                  return;
                }

                // Check if user grabbed the right-edge Rim Resize Handle (generous 26px touch target!)
                final handleScreen = _inferToScreen(_cx + _r, _cy, canvasSize);
                final centerScreen = _inferToScreen(_cx, _cy, canvasSize);
                final distToHandle =
                    (d.localFocalPoint - handleScreen).distance;
                final distToRim =
                    ((d.localFocalPoint - centerScreen).distance -
                            (_r * effScale))
                        .abs();

                if (distToHandle <= 26.0 ||
                    (_r * effScale >= 26.0 && distToRim <= 14.0)) {
                  _activeDrag = _ActivePointerDrag.resizeRim;
                } else {
                  _activeDrag = _ActivePointerDrag.moveCenter;
                }
              },
              onScaleUpdate: (d) {
                final focalDelta = d.localFocalPoint - _lastFocalLocal;
                _lastFocalLocal = d.localFocalPoint;

                // Two-finger pinch-to-zoom + simultaneous pan on mobile / trackpad!
                if (d.pointerCount >= 2 || (d.scale - 1.0).abs() > 0.01) {
                  final anchorInfer = _screenToInfer(
                    d.localFocalPoint - focalDelta,
                    canvasSize,
                  );
                  setState(() {
                    _zoom = (_scaleStartZoom * d.scale).clamp(
                      _minZoom,
                      _maxZoom,
                    );
                    final newEff = baseScale * _zoom;
                    _viewCx =
                        anchorInfer.dx -
                        (d.localFocalPoint.dx - w * 0.5) / newEff;
                    _viewCy =
                        anchorInfer.dy -
                        (d.localFocalPoint.dy - h * 0.5) / newEff;
                    _clampAll();
                  });
                  return;
                }

                setState(() {
                  if (_activeDrag == _ActivePointerDrag.panView) {
                    _viewCx -= focalDelta.dx / effScale;
                    _viewCy -= focalDelta.dy / effScale;
                  } else if (_activeDrag == _ActivePointerDrag.resizeRim) {
                    final ptInfer = _screenToInfer(
                      d.localFocalPoint,
                      canvasSize,
                    );
                    final newR = (ptInfer - Offset(_cx, _cy)).distance;
                    _r = newR.clamp(_minR, _maxR);
                  } else {
                    _cx += focalDelta.dx / effScale;
                    _cy += focalDelta.dy / effScale;
                  }
                  _clampAll();
                });
              },
              onScaleEnd: (_) => _activeDrag = _ActivePointerDrag.none,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: const Color(0xFF0B0F17),
                      child: CustomPaint(
                        painter: _ZoomableCircleCanvasPainter(
                          image: widget.uiImage,
                          inferW: _inferW,
                          inferH: _inferH,
                          cx: _cx,
                          cy: _cy,
                          r: _r,
                          viewCx: _viewCx,
                          viewCy: _viewCy,
                          zoom: _zoom,
                          autoCx: hasAuto ? _autoSticker.centerX : null,
                          autoCy: hasAuto ? _autoSticker.centerY : null,
                          autoR: autoR,
                          showResizeHandle:
                              _mode == _DragInteractionMode.moveCircle,
                        ),
                      ),
                    ),

                    // Top-Left Floating Live Readout + Interaction Hint Pill
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC0F172A),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Text(
                              hasAuto
                                  ? '${_zoom.toStringAsFixed(1)}×  ·  Ø ${(_r * 2).toStringAsFixed(1)} px (Auto ${(autoR! * 2).toStringAsFixed(1)} px)'
                                  : '${_zoom.toStringAsFixed(1)}×  ·  Ø ${(_r * 2).toStringAsFixed(1)} px',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.6,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [ui.FontFeature.tabularFigures()],
                              ),
                            ),
                          ),

                          // Mode Toggle: Move Circle vs Pan Photo
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xD90F172A),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _CanvasModeChip(
                                  icon: CupertinoIcons.move,
                                  label: 'Move Circle',
                                  active:
                                      _mode == _DragInteractionMode.moveCircle,
                                  onTap: () => setState(
                                    () => _mode =
                                        _DragInteractionMode.moveCircle,
                                  ),
                                ),
                                _CanvasModeChip(
                                  icon: CupertinoIcons.hand_draw,
                                  label: 'Pan Photo',
                                  active:
                                      _mode == _DragInteractionMode.panPhoto,
                                  onTap: () => setState(
                                    () => _mode = _DragInteractionMode.panPhoto,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Bottom-Left Subtle Helper Caption on Canvas
                    Positioned(
                      left: 10,
                      bottom: 8,
                      right: 10,
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xB80F172A),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              isNarrow
                                  ? 'Pinch or tap 5× / 10× to zoom · Drag green ring or ↔ handle'
                                  : 'Scroll wheel or click 5× / 10× to zoom · Drag ring to move · Drag ↔ handle to resize',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 11.2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        ),
      );
    }

    final headerAndWarnings = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Row
        Row(
          children: [
            Expanded(
              child: Text(
                isNarrow
                    ? 'Adjust Sticker Circle'
                    : 'Adjust Sticker Circle by Hand (Optional)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.label,
                  fontSize: isNarrow ? 16.8 : 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              ),
              onPressed: () => setState(() => _showRules = !_showRules),
              icon: Icon(
                CupertinoIcons.question_circle,
                size: 14.5,
                color: c.accent,
              ),
              label: Text(
                _showRules
                    ? 'Hide Rule'
                    : (isNarrow ? 'Curved Rule' : 'Curved Sticker Rule'),
                style: TextStyle(
                  color: c.accent,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
              onPressed: () => Navigator.pop(context, null),
              icon: Icon(
                CupertinoIcons.xmark,
                size: 18,
                color: c.secondaryLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // CRITICAL ACCURACY CAUTION BANNER
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: c.amber.withValues(alpha: c.isDark ? 0.16 : 0.11),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: c.amber.withValues(alpha: 0.42),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.5),
                child: Icon(
                  CupertinoIcons.exclamationmark_triangle_fill,
                  size: 16,
                  color: c.amber,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Only use this if the auto-detected circle is obviously too small, too large, or off the sticker',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 12.6,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bigDrift
                          ? 'Caution: Your circle differs by ${radiusDiffPct >= 0 ? '+' : ''}${radiusDiffPct.toStringAsFixed(0)}% from auto-detection (shifts 3D weight by ~${weightShiftPct >= 0 ? '+' : ''}${weightShiftPct.toStringAsFixed(0)}%). Tap "Use Auto-Detected" below unless the dashed blue auto-ring was clearly wrong.'
                          : 'Manual tweaks usually hurt accuracy when auto-detection is already close — even a 2–3 px size error shifts 3D weight heavily. Dashed blue ring = automatic lock.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 11.9,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Collapsible Curved-Flank Two-Opposite-Points Rule
        if (_showRules) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.surfaceWell,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: CustomPaint(
                    painter: _MiniOppositePointsHintPainter(dotColor: c.red),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Curved / tilted sticker rule: keep the green ring a 1:1 true circle and size it so the yellow oval touches at minimum two opposite points across its widest span.',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 12.0,
                      height: 1.38,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),

        // DEDICATED ZOOM BAR (Works on Chrome Web & Android without native pinch!)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: c.surfaceWell,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(CupertinoIcons.search, size: 14, color: c.accent),
                  const SizedBox(width: 5),
                  Text(
                    'Zoom',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 7),
                  _TinyNudgeBtn(
                    icon: CupertinoIcons.minus,
                    tooltip: 'Zoom out',
                    onTap: () => _setZoomCenteredOnSticker(_zoom / 1.35),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                        activeTrackColor: c.accent,
                        inactiveTrackColor: c.separator,
                        thumbColor: c.accent,
                      ),
                      child: Slider(
                        value: _zoom,
                        min: _minZoom,
                        max: _maxZoom,
                        onChanged: _setZoomCenteredOnSticker,
                      ),
                    ),
                  ),
                  _TinyNudgeBtn(
                    icon: CupertinoIcons.plus,
                    tooltip: 'Zoom in',
                    onTap: () => _setZoomCenteredOnSticker(_zoom * 1.35),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                alignment: WrapAlignment.end,
                children: [
                  _ZoomPresetPill(
                    label: 'Fit 1×',
                    active: _zoom <= 1.15,
                    onTap: () => setState(() {
                      _zoom = 1.0;
                      _clampAll();
                    }),
                  ),
                  _ZoomPresetPill(
                    label: 'Sticker 5×',
                    active: _zoom >= 4.2 && _zoom < 8.0,
                    onTap: () => _focusOnCircle(targetZoom: 5.5),
                  ),
                  _ZoomPresetPill(
                    label: 'Close 10×',
                    active: _zoom >= 8.0,
                    onTap: () => _focusOnCircle(targetZoom: 10.0),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    );

    final bottomControls = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        // Circle Diameter Slider + Sub-Pixel Fine Nudge Controls
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: c.surfaceWell,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Size',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 12.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _TinyNudgeBtn(
                    icon: CupertinoIcons.minus,
                    tooltip: 'Smaller (−$stepPx px)',
                    onTap: () => setState(() {
                      _r = (_r - stepPx).clamp(_minR, _maxR);
                    }),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                        activeTrackColor: c.accent,
                        inactiveTrackColor: c.separator,
                        thumbColor: c.accent,
                      ),
                      child: Slider(
                        value: _r,
                        min: _minR,
                        max: _maxR,
                        onChanged: (val) => setState(() => _r = val),
                      ),
                    ),
                  ),
                  _TinyNudgeBtn(
                    icon: CupertinoIcons.plus,
                    tooltip: 'Larger (+$stepPx px)',
                    onTap: () => setState(() {
                      _r = (_r + stepPx).clamp(_minR, _maxR);
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  Text(
                    'Fine Nudge (±$stepPx px)',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 11.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _TinyNudgeBtn(
                        icon: CupertinoIcons.chevron_left,
                        tooltip: 'Left $stepPx px',
                        onTap: () => setState(() {
                          _cx -= stepPx;
                          _clampAll();
                        }),
                      ),
                      _TinyNudgeBtn(
                        icon: CupertinoIcons.chevron_up,
                        tooltip: 'Up $stepPx px',
                        onTap: () => setState(() {
                          _cy -= stepPx;
                          _clampAll();
                        }),
                      ),
                      _TinyNudgeBtn(
                        icon: CupertinoIcons.chevron_down,
                        tooltip: 'Down $stepPx px',
                        onTap: () => setState(() {
                          _cy += stepPx;
                          _clampAll();
                        }),
                      ),
                      _TinyNudgeBtn(
                        icon: CupertinoIcons.chevron_right,
                        tooltip: 'Right $stepPx px',
                        onTap: () => setState(() {
                          _cx += stepPx;
                          _clampAll();
                        }),
                      ),
                      _TinyNudgeBtn(
                        icon: CupertinoIcons.scope,
                        tooltip: 'Center view on circle',
                        onTap: () => _focusOnCircle(
                          targetZoom: math.max(_zoom, _idealStickerZoom(_r)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Footer Action Bar (Prominent "Use Auto-Detected" safety exit!)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (hasAuto)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.label,
                  side: BorderSide(color: c.separator),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  widget.onResetToAuto?.call();
                  Navigator.pop(context, null);
                },
                icon: Icon(
                  CupertinoIcons.arrow_counterclockwise,
                  size: 14,
                  color: c.accent,
                ),
                label: Text(
                  isNarrow
                      ? 'Use Auto'
                      : 'Use Auto-Detected (Recommended)',
                  style: const TextStyle(
                    fontSize: 12.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              const SizedBox.shrink(),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isNarrow ? 12 : 14,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.pop(
                    context,
                    ManualStickerCoords(
                      centerX: double.parse(_cx.toStringAsFixed(2)),
                      centerY: double.parse(_cy.toStringAsFixed(2)),
                      radiusPx: double.parse(_r.toStringAsFixed(2)),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.checkmark_alt, size: 15.5),
                  label: Text(
                    isNarrow ? 'Apply Circle' : 'Apply Manual Circle',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final dialogMaxH = (mq.height - (isNarrow ? 24 : 44)).clamp(360.0, 840.0);
    final canvasH = (dialogMaxH * (isNarrow ? 0.34 : 0.48)).clamp(220.0, 400.0);
    final lockOuterScroll = _canvasPointers > 0;

    return Dialog(
      backgroundColor: c.cardSolid,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 10 : 24,
        vertical: isNarrow ? 10 : 20,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 860,
          maxHeight: dialogMaxH,
        ),
        child: Padding(
          padding: EdgeInsets.all(isNarrow ? 13 : 18),
          child: SingleChildScrollView(
            physics: lockOuterScroll
                ? const NeverScrollableScrollPhysics()
                : const ClampingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerAndWarnings,
                buildInteractiveViewport(height: canvasH),
                bottomControls,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomPresetPill extends StatelessWidget {
  const _ZoomPresetPill({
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
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? c.accent : c.cardSolid,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: active ? c.accent : c.separator),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : c.label,
            fontSize: 11.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _CanvasModeChip extends StatelessWidget {
  const _CanvasModeChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF2563EB) : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: active ? 1.0 : 0.74),
                  fontSize: 11.3,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TinyNudgeBtn extends StatelessWidget {
  const _TinyNudgeBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: c.cardSolid,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.separator),
          ),
          child: Icon(icon, size: 14.5, color: c.label),
        ),
      ),
    );
  }
}

/// Interactive Zoomable (`1×`–`14×`) Canvas Painter.
/// Keeps the green circle hairline razor-thin in screen space at every zoom level
/// so individual yellow sticker edge pixels stay 100% visible underneath!
class _ZoomableCircleCanvasPainter extends CustomPainter {
  _ZoomableCircleCanvasPainter({
    required this.image,
    required this.inferW,
    required this.inferH,
    required this.cx,
    required this.cy,
    required this.r,
    required this.viewCx,
    required this.viewCy,
    required this.zoom,
    required this.showResizeHandle,
    this.autoCx,
    this.autoCy,
    this.autoR,
  });

  final ui.Image image;
  final double inferW;
  final double inferH;
  final double cx;
  final double cy;
  final double r;
  final double viewCx;
  final double viewCy;
  final double zoom;
  final bool showResizeHandle;
  final double? autoCx;
  final double? autoCy;
  final double? autoR;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final baseScale = math.min(size.width / inferW, size.height / inferH);
    final effScale = baseScale * zoom;

    // Destination rect of the full image under `(viewCx, viewCy, zoom)`
    final dstLeft = size.width * 0.5 - viewCx * effScale;
    final dstTop = size.height * 0.5 - viewCy * effScale;
    final dstRect = Rect.fromLTWH(
      dstLeft,
      dstTop,
      inferW * effScale,
      inferH * effScale,
    );
    final srcRect = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );

    // Crisp pixel inspection at high zoom (`FilterQuality.low` avoids muddy bicubic blur)
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()
        ..filterQuality = zoom >= 4.0 ? FilterQuality.low : FilterQuality.medium,
    );

    // 1. Optional Auto-Detected Ghost Reference Ring (dashed cyan) so user sees if they drift!
    if (autoCx != null && autoCy != null && autoR != null) {
      final acx = size.width * 0.5 + (autoCx! - viewCx) * effScale;
      final acy = size.height * 0.5 + (autoCy! - viewCy) * effScale;
      final ar = math.max(3.0, autoR! * effScale);
      final moved =
          (autoCx! - cx).abs() > 0.35 ||
          (autoCy! - cy).abs() > 0.35 ||
          (autoR! - r).abs() > 0.35;
      if (moved) {
        final dashPaint = Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25;
        const dashes = 28;
        for (var i = 0; i < dashes; i++) {
          final a0 = (i / dashes) * math.pi * 2;
          final a1 = a0 + (math.pi * 2 / dashes) * 0.55;
          canvas.drawArc(
            Rect.fromCircle(center: Offset(acx, acy), radius: ar),
            a0,
            a1 - a0,
            false,
            dashPaint,
          );
        }
      }
    }

    // 2. Active True 1:1 Geometric Green Circle (screen-space hairline so rim never obscures pixels)
    final scx = size.width * 0.5 + (cx - viewCx) * effScale;
    final scy = size.height * 0.5 + (cy - viewCy) * effScale;
    final sr = math.max(3.5, r * effScale);
    final center = Offset(scx, scy);

    canvas.drawCircle(
      center,
      sr,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    final greenStroke = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.86)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, sr, greenStroke);

    // Outer cardinal ticks (outside the circle perimeter so the sticker edge stays 100% clear)
    final tickPaint = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    const tickStart = 3.0;
    const tickEnd = 8.5;
    canvas.drawLine(
      Offset(scx, scy - sr - tickEnd),
      Offset(scx, scy - sr - tickStart),
      tickPaint,
    );
    canvas.drawLine(
      Offset(scx, scy + sr + tickStart),
      Offset(scx, scy + sr + tickEnd),
      tickPaint,
    );
    canvas.drawLine(
      Offset(scx - sr - tickEnd, scy),
      Offset(scx - sr - tickStart, scy),
      tickPaint,
    );
    if (!showResizeHandle) {
      canvas.drawLine(
        Offset(scx + sr + tickStart, scy),
        Offset(scx + sr + tickEnd, scy),
        tickPaint,
      );
    }

    // Open-center micro crosshair
    const arm = 5.5;
    const gap = 2.2;
    canvas.drawLine(Offset(scx - arm, scy), Offset(scx - gap, scy), tickPaint);
    canvas.drawLine(Offset(scx + gap, scy), Offset(scx + arm, scy), tickPaint);
    canvas.drawLine(Offset(scx, scy - arm), Offset(scx, scy - gap), tickPaint);
    canvas.drawLine(Offset(scx, scy + gap), Offset(scx, scy + arm), tickPaint);

    // 3. Direct Rim-Drag Resize Handle on the Right Edge (`(scx + sr, scy)`)
    if (showResizeHandle) {
      final handlePt = Offset(scx + sr, scy);
      canvas.drawCircle(
        handlePt,
        9.5,
        Paint()..color = const Color(0xCC0F172A),
      );
      canvas.drawCircle(
        handlePt,
        9.5,
        Paint()
          ..color = const Color(0xFF22C55E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      // Tiny left-right ↔ chevrons inside the handle
      final arrowPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        handlePt + const Offset(-4.2, 0),
        handlePt + const Offset(4.2, 0),
        arrowPaint,
      );
      canvas.drawLine(
        handlePt + const Offset(-4.2, 0),
        handlePt + const Offset(-2.0, -2.2),
        arrowPaint,
      );
      canvas.drawLine(
        handlePt + const Offset(-4.2, 0),
        handlePt + const Offset(-2.0, 2.2),
        arrowPaint,
      );
      canvas.drawLine(
        handlePt + const Offset(4.2, 0),
        handlePt + const Offset(2.0, -2.2),
        arrowPaint,
      );
      canvas.drawLine(
        handlePt + const Offset(4.2, 0),
        handlePt + const Offset(2.0, 2.2),
        arrowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ZoomableCircleCanvasPainter old) =>
      old.cx != cx ||
      old.cy != cy ||
      old.r != r ||
      old.viewCx != viewCx ||
      old.viewCy != viewCy ||
      old.zoom != zoom ||
      old.showResizeHandle != showResizeHandle ||
      old.image != image;
}

class _ZoomLoupePainter extends CustomPainter {
  _ZoomLoupePainter({
    required this.image,
    required this.inferW,
    required this.inferH,
    required this.cx,
    required this.cy,
    required this.r,
  });

  final ui.Image image;
  final double inferW;
  final double inferH;
  final double cx;
  final double cy;
  final double r;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(Colors.black87, BlendMode.src);

    final rawRatioX = image.width / inferW;
    final rawRatioY = image.height / inferH;
    final padInfer = math.max(24.0, r * 2.2);

    final srcRect = Rect.fromLTRB(
      (cx - padInfer) * rawRatioX,
      (cy - padInfer) * rawRatioY,
      (cx + padInfer) * rawRatioX,
      (cy + padInfer) * rawRatioY,
    );
    final dstRect = Offset.zero & size;
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()..filterQuality = FilterQuality.low,
    );

    final loupeCenter = Offset(size.width / 2, size.height / 2);
    final loupeRadius = (r / (padInfer * 2.0)) * size.width;

    canvas.drawCircle(
      loupeCenter,
      loupeRadius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final green = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawCircle(loupeCenter, loupeRadius, green);

    final crossPaint = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95;
    const arm = 5.0;
    const gap = 2.0;
    canvas.drawLine(
      Offset(loupeCenter.dx - arm, loupeCenter.dy),
      Offset(loupeCenter.dx - gap, loupeCenter.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(loupeCenter.dx + gap, loupeCenter.dy),
      Offset(loupeCenter.dx + arm, loupeCenter.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(loupeCenter.dx, loupeCenter.dy - arm),
      Offset(loupeCenter.dx, loupeCenter.dy - gap),
      crossPaint,
    );
    canvas.drawLine(
      Offset(loupeCenter.dx, loupeCenter.dy + gap),
      Offset(loupeCenter.dx, loupeCenter.dy + arm),
      crossPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ZoomLoupePainter old) =>
      old.cx != cx || old.cy != cy || old.r != r || old.image != image;
}

class _MiniOppositePointsHintPainter extends CustomPainter {
  const _MiniOppositePointsHintPainter({required this.dotColor});
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const radius = 19.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.30);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: radius * 1.25,
        height: radius * 2.0,
      ),
      Paint()..color = const Color(0xFFEAB308),
    );

    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = const Color(0xFF22C55E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    for (final pt in [const Offset(0, -radius), const Offset(0, radius)]) {
      canvas.drawCircle(pt, 3.3, Paint()..color = dotColor);
      canvas.drawCircle(
        pt,
        3.3,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
