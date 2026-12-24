import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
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
    return (_kBackendMaxInferWidth, math.max(1.0, (rawH * scale).roundToDouble()));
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
            : _FullCircleCanvasPainter(
                image: img,
                inferW: inferW,
                inferH: inferH,
                cx: widget.centerX,
                cy: widget.centerY,
                r: widget.radiusPx,
              ),
      ),
    );
  }
}

/// Optional interactive dialog for adjusting the yellow sticker ring by hand.
/// Enforces a STRICT 1:1 true geometric circle (`radiusPx`) and guides the user
/// to touch a bent/curved sticker at a minimum of two opposite points.
Future<ManualStickerCoords?> showManualStickerCircleDialog(
  BuildContext context, {
  required WeighQueueItem item,
  VoidCallback? onResetToAuto,
}) async {
  final uiImage = await _decodeUiImage(item.imageBytes);
  if (!context.mounted) return null;

  final (inferW, inferH) = _computeBackendInferSize(uiImage);
  final autoSticker = item.stickerPreview?.sticker;

  var cx =
      item.manualCenterX ??
      autoSticker?.centerX ??
      (inferW * 0.50);
  var cy =
      item.manualCenterY ??
      autoSticker?.centerY ??
      (inferH * 0.48);
  var r =
      item.manualRadiusPx ??
      autoSticker?.radiusPx ??
      (math.min(inferW, inferH) * 0.055).clamp(8.0, 140.0);

  final minR = 4.0;
  final maxR = (math.min(inferW, inferH) * 0.30).clamp(40.0, 260.0);
  r = r.clamp(minR, maxR);

  return showDialog<ManualStickerCoords?>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModal) {
          final c = HigColors.of(ctx);
          final isNarrow = MediaQuery.sizeOf(ctx).width < 640;

          void clampCenter() {
            cx = cx.clamp(2.0, inferW - 2.0);
            cy = cy.clamp(2.0, inferH - 2.0);
            r = r.clamp(minR, maxR);
          }

          return Dialog(
            backgroundColor: c.cardSolid,
            insetPadding: EdgeInsets.symmetric(
              horizontal: isNarrow ? 12 : 28,
              vertical: isNarrow ? 14 : 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: EdgeInsets.all(isNarrow ? 16 : 22),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Optional Manual Calibration',
                                  style: TextStyle(
                                    color: c.accent,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Adjust Sticker Circle by Hand',
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: isNarrow ? 18.5 : 21,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(ctx, null),
                            icon: Icon(
                              CupertinoIcons.xmark,
                              size: 18,
                              color: c.secondaryLabel,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Bent / Angled Sticker Direction Banner (True Circle + Two Opposite Points!)
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: c.surfaceWell,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 52,
                              height: 52,
                              child: CustomPaint(
                                painter: _MiniOppositePointsHintPainter(
                                  dotColor: c.red,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'True Circle Rule — Touch Minimum Two Opposite Points',
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 13.4,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'The green ring stays a true circle. Drag to move and slide to resize. If the yellow sticker is bent or angled into an oval, make its outer edge touch the circle at two opposite points across its widest span.',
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
                      ),
                      const SizedBox(height: 14),

                      // Interactive Drag Canvas + Live 3.5x Loupe
                      LayoutBuilder(
                        builder: (ctx, cns) {
                          final canvasHeight = isNarrow ? 255.0 : 330.0;
                          final sideBySide = cns.maxWidth >= 560;

                          final dragCanvas = LayoutBuilder(
                            builder: (ctx, boxCns) {
                              final availW = boxCns.maxWidth;
                              final scale = math.min(
                                availW / inferW,
                                canvasHeight / inferH,
                              );
                              final drawnW = inferW * scale;
                              final drawnH = inferH * scale;
                              final offX = (availW - drawnW) / 2.0;
                              final offY = (canvasHeight - drawnH) / 2.0;

                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapUp: (details) {
                                  final lx =
                                      (details.localPosition.dx - offX) / scale;
                                  final ly =
                                      (details.localPosition.dy - offY) / scale;
                                  if (lx >= 0 &&
                                      lx <= inferW &&
                                      ly >= 0 &&
                                      ly <= inferH) {
                                    setModal(() {
                                      cx = lx;
                                      cy = ly;
                                      clampCenter();
                                    });
                                  }
                                },
                                onPanUpdate: (details) {
                                  setModal(() {
                                    cx += details.delta.dx / scale;
                                    cy += details.delta.dy / scale;
                                    clampCenter();
                                  });
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    height: canvasHeight,
                                    width: double.infinity,
                                    color: Colors.black87,
                                    child: CustomPaint(
                                      painter: _FullCircleCanvasPainter(
                                        image: uiImage,
                                        inferW: inferW,
                                        inferH: inferH,
                                        cx: cx,
                                        cy: cy,
                                        r: r,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );

                          final loupePanel = Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.surfaceWell,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: SizedBox(
                                    width: 132,
                                    height: 132,
                                    child: CustomPaint(
                                      painter: _ZoomLoupePainter(
                                        image: uiImage,
                                        inferW: inferW,
                                        inferH: inferH,
                                        cx: cx,
                                        cy: cy,
                                        r: r,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Live 3.5× Zoom',
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 12.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ø ${(r * 2).toStringAsFixed(1)} px',
                                  style: TextStyle(
                                    color: c.accent,
                                    fontSize: 12.4,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Fine 1-px Nudge Pad
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _TinyNudgeBtn(
                                      icon: CupertinoIcons.chevron_left,
                                      tooltip: 'Left 1 px',
                                      onTap: () => setModal(() {
                                        cx -= 1.0;
                                        clampCenter();
                                      }),
                                    ),
                                    const SizedBox(width: 4),
                                    _TinyNudgeBtn(
                                      icon: CupertinoIcons.chevron_up,
                                      tooltip: 'Up 1 px',
                                      onTap: () => setModal(() {
                                        cy -= 1.0;
                                        clampCenter();
                                      }),
                                    ),
                                    const SizedBox(width: 4),
                                    _TinyNudgeBtn(
                                      icon: CupertinoIcons.chevron_down,
                                      tooltip: 'Down 1 px',
                                      onTap: () => setModal(() {
                                        cy += 1.0;
                                        clampCenter();
                                      }),
                                    ),
                                    const SizedBox(width: 4),
                                    _TinyNudgeBtn(
                                      icon: CupertinoIcons.chevron_right,
                                      tooltip: 'Right 1 px',
                                      onTap: () => setModal(() {
                                        cx += 1.0;
                                        clampCenter();
                                      }),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );

                          if (!sideBySide) {
                            return Column(
                              children: [
                                dragCanvas,
                                const SizedBox(height: 10),
                                loupePanel,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: dragCanvas),
                              const SizedBox(width: 14),
                              SizedBox(width: 168, child: loupePanel),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),

                      // True Circle Size (Diameter / Radius) Slider + Fine Step Buttons
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceWell,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Circle Size',
                              style: TextStyle(
                                color: c.label,
                                fontSize: 13.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _TinyNudgeBtn(
                              icon: CupertinoIcons.minus,
                              tooltip: 'Smaller (−0.5 px)',
                              onTap: () => setModal(() {
                                r = (r - 0.5).clamp(minR, maxR);
                              }),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(ctx).copyWith(
                                  activeTrackColor: c.accent,
                                  inactiveTrackColor: c.separator,
                                  thumbColor: c.accent,
                                ),
                                child: Slider(
                                  value: r,
                                  min: minR,
                                  max: maxR,
                                  onChanged: (val) => setModal(() => r = val),
                                ),
                              ),
                            ),
                            _TinyNudgeBtn(
                              icon: CupertinoIcons.plus,
                              tooltip: 'Larger (+0.5 px)',
                              onTap: () => setModal(() {
                                r = (r + 0.5).clamp(minR, maxR);
                              }),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Footer Actions
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          if (autoSticker != null && autoSticker.found)
                            TextButton.icon(
                              onPressed: () {
                                onResetToAuto?.call();
                                Navigator.pop(ctx, null);
                              },
                              icon: const Icon(
                                CupertinoIcons.arrow_counterclockwise,
                                size: 15,
                              ),
                              label: const Text('Reset to Auto-Detected'),
                            )
                          else
                            const SizedBox.shrink(),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, null),
                                child: const Text('Cancel'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: () => Navigator.pop(
                                  ctx,
                                  ManualStickerCoords(
                                    centerX: double.parse(
                                      cx.toStringAsFixed(2),
                                    ),
                                    centerY: double.parse(
                                      cy.toStringAsFixed(2),
                                    ),
                                    radiusPx: double.parse(
                                      r.toStringAsFixed(2),
                                    ),
                                  ),
                                ),
                                icon: const Icon(
                                  CupertinoIcons.checkmark_alt,
                                  size: 16,
                                ),
                                label: const Text('Apply Circle'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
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
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: c.cardSolid,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.separator),
          ),
          child: Icon(icon, size: 14, color: c.label),
        ),
      ),
    );
  }
}

class _FullCircleCanvasPainter extends CustomPainter {
  _FullCircleCanvasPainter({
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
    final scale = math.min(size.width / inferW, size.height / inferH);
    final drawnW = inferW * scale;
    final drawnH = inferH * scale;
    final offX = (size.width - drawnW) / 2.0;
    final offY = (size.height - drawnH) / 2.0;

    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dst = Rect.fromLTWH(offX, offY, drawnW, drawnH);
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );

    final scx = offX + cx * scale;
    final scy = offY + cy * scale;
    final sr = math.max(3.0, r * scale);
    final center = Offset(scx, scy);

    // Subtle translucent halo + hairline true geometric circle so the sticker
    // rim underneath remains clearly visible for exact alignment
    canvas.drawCircle(
      center,
      sr,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final greenStroke = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    canvas.drawCircle(center, sr, greenStroke);

    // Subtle outer cardinal tick marks (outside the rim so edges stay clear)
    final tickPaint = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    const tickStart = 2.5;
    const tickEnd = 7.5;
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
    canvas.drawLine(
      Offset(scx + sr + tickStart, scy),
      Offset(scx + sr + tickEnd, scy),
      tickPaint,
    );
    // Fine translucent center crosshair with open center gap
    const arm = 5.0;
    const gap = 1.8;
    canvas.drawLine(Offset(scx - arm, scy), Offset(scx - gap, scy), tickPaint);
    canvas.drawLine(Offset(scx + gap, scy), Offset(scx + arm, scy), tickPaint);
    canvas.drawLine(Offset(scx, scy - arm), Offset(scx, scy - gap), tickPaint);
    canvas.drawLine(Offset(scx, scy + gap), Offset(scx, scy + arm), tickPaint);
  }

  @override
  bool shouldRepaint(covariant _FullCircleCanvasPainter old) =>
      old.cx != cx || old.cy != cy || old.r != r || old.image != image;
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
    final padInfer = math.max(28.0, r * 2.5);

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
      Paint()..filterQuality = FilterQuality.medium,
    );

    final loupeCenter = Offset(size.width / 2, size.height / 2);
    final loupeRadius = (r / (padInfer * 2.0)) * size.width;

    // Translucent hairline ring & fine crosshair so sticker pixels stay visible underneath
    canvas.drawCircle(
      loupeCenter,
      loupeRadius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    final green = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    canvas.drawCircle(loupeCenter, loupeRadius, green);

    final crossPaint = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    const arm = 5.0;
    const gap = 1.8;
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
  _MiniOppositePointsHintPainter({required this.dotColor});

  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    const rad = 20.0;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.26);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rad * 1.25, height: rad * 2),
      Paint()..color = const Color(0xFFEAB308),
    );
    canvas.drawCircle(
      Offset.zero,
      rad,
      Paint()
        ..color = const Color(0xFF22C55E).withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    for (final pt in [const Offset(0, -rad), const Offset(0, rad)]) {
      canvas.drawCircle(pt, 3.6, Paint()..color = dotColor);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniOppositePointsHintPainter oldDelegate) =>
      false;
}
