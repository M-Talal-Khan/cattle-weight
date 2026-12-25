import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/apple_hig.dart';

class _RepaintSignal extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// GPU-friendly Optical Depth & Topographic Calibration Backdrop.
/// Replaces the old spiderweb lines with soft drifting atmospheric light pools,
/// subtle elevation isoline arcs, and precision photogrammetric micro-reticles (`+`)
/// that gently ripple in depth without ever cluttering typography.
/// Repaints ONLY the CustomPaint layer via ChangeNotifier (zero widget-tree setState rebuilds).
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.calmMode = false,
  });

  final Widget child;
  final bool calmMode;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final _RepaintSignal _repaint;
  Offset? _pointer;
  Offset _smoothPointer = Offset.zero;
  bool _hasPointer = false;
  double _time = 0.0;
  Size _lastSize = Size.zero;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _repaint = _RepaintSignal();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.of(context).disableAnimations;
    if (disable != _reducedMotion) {
      _reducedMotion = disable;
    }
    if (_reducedMotion) {
      if (_ticker.isActive) _ticker.stop();
      _repaint.ping();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final nextTime = elapsed.inMicroseconds / 1000000.0;
    final dt = (nextTime - _time).clamp(0.0, 0.05);
    _time = nextTime;
    if (_lastSize == Size.zero) return;

    final target = _pointer;
    if (target != null) {
      if (!_hasPointer) {
        _smoothPointer = target;
        _hasPointer = true;
      } else {
        final alpha = (dt * 9.0).clamp(0.0, 1.0);
        _smoothPointer = Offset.lerp(_smoothPointer, target, alpha)!;
      }
    } else {
      _hasPointer = false;
    }
    _repaint.ping();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (e) {
        if (e.kind == PointerDeviceKind.mouse) {
          _pointer = e.localPosition;
        }
      },
      onPointerMove: (e) {
        if (e.kind == PointerDeviceKind.mouse) {
          _pointer = e.localPosition;
        }
      },
      child: MouseRegion(
        onExit: (_) => _pointer = null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final nextSize = Size(constraints.maxWidth, constraints.maxHeight);
            if (_lastSize != nextSize) {
              _lastSize = nextSize;
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: c.canvas),
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _OpticalDepthFieldPainter(
                      timeProvider: () => _time,
                      pointerProvider: () => _hasPointer ? _smoothPointer : null,
                      colors: c,
                      calmMode: widget.calmMode,
                      repaint: _repaint,
                    ),
                  ),
                ),
                widget.child,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OpticalDepthFieldPainter extends CustomPainter {
  _OpticalDepthFieldPainter({
    required this.timeProvider,
    required this.pointerProvider,
    required this.colors,
    required this.calmMode,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final double Function() timeProvider;
  final Offset? Function() pointerProvider;
  final HigColors colors;
  final bool calmMode;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final t = timeProvider();
    final isMobile = size.width < 600;
    final ptr = isMobile ? null : pointerProvider();
    final intensity = calmMode ? 0.48 : 1.0;

    // 1. Soft drifting atmospheric optical light pools
    final p1Center = Offset(
      size.width * (0.24 + 0.14 * math.sin(t * 0.28)) +
          (ptr != null ? (ptr.dx - size.width * 0.5) * 0.08 : 0.0),
      size.height * (0.22 + 0.10 * math.cos(t * 0.23)) +
          (ptr != null ? (ptr.dy - size.height * 0.5) * 0.08 : 0.0),
    );
    final p2Center = Offset(
      size.width * (0.78 + 0.12 * math.cos(t * 0.24)),
      size.height * (0.64 + 0.12 * math.sin(t * 0.31)),
    );
    final radius1 = math.max(size.width, size.height) * 0.52;
    final radius2 = math.max(size.width, size.height) * 0.46;

    final alpha1 = (colors.isDark ? 0.095 : 0.058) * intensity;
    final alpha2 = (colors.isDark ? 0.065 : 0.038) * intensity;

    canvas.drawCircle(
      p1Center,
      radius1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.accent.withValues(alpha: alpha1),
            colors.accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: p1Center, radius: radius1)),
    );
    final secondaryTint = colors.isDark
        ? const Color(0xFF38BDF8)
        : const Color(0xFF0EA5E9);
    canvas.drawCircle(
      p2Center,
      radius2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            secondaryTint.withValues(alpha: alpha2),
            secondaryTint.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: p2Center, radius: radius2)),
    );

    // 2. Gentle topographic depth-contour isoline arcs (marketing/full mode)
    if (!calmMode) {
      final contourPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = colors.accent.withValues(
          alpha: colors.isDark ? 0.075 : 0.052,
        );
      for (var k = 0; k < 3; k++) {
        final phase = t * 0.35 + k * 1.4;
        final yBase = size.height * (0.20 + k * 0.28);
        final sway = math.sin(phase) * 28.0;
        final path = Path()
          ..moveTo(-20, yBase + sway)
          ..cubicTo(
            size.width * 0.32,
            yBase - 54.0 - sway * 0.8,
            size.width * 0.68,
            yBase + 58.0 + sway * 0.9,
            size.width + 20,
            yBase - sway * 0.6,
          );
        canvas.drawPath(path, contourPaint);
      }
    }

    // 3. Precision photogrammetric calibration micro-reticle lattice (`+`)
    final step = isMobile ? 104.0 : 88.0;
    final cols = (size.width / step).ceil() + 1;
    final rows = (size.height / step).ceil() + 1;
    final baseReticle = colors.isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final crossPaint = Paint()
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final baseAlpha = (colors.isDark ? 0.13 : 0.105) * intensity;

    for (var r = 0; r < rows; r++) {
      final baseY = r * step + step * 0.45;
      if (baseY > size.height + 12) continue;
      for (var cIdx = 0; cIdx < cols; cIdx++) {
        final baseX = cIdx * step + step * 0.45;
        if (baseX > size.width + 12) continue;

        final wave = math.sin(cIdx * 0.55 + r * 0.45 - t * 1.15);
        var dx = wave * 2.4 * intensity;
        var dy = math.cos(cIdx * 0.42 - r * 0.52 + t * 0.95) * 2.4 * intensity;
        var boost = 0.0;

        if (ptr != null) {
          final px = baseX - ptr.dx;
          final py = baseY - ptr.dy;
          final distSq = px * px + py * py;
          if (distSq < 210 * 210 && distSq > 1.0) {
            final dist = math.sqrt(distSq);
            boost = (1.0 - dist / 210.0);
            final push = boost * boost * 10.0;
            dx += (px / dist) * push;
            dy += (py / dist) * push;
          }
        }

        final cx = baseX + dx;
        final cy = baseY + dy;
        final arm = 2.4 + boost * 1.8;
        final alpha = (baseAlpha + (wave * 0.025 * intensity) + boost * 0.28)
            .clamp(0.02, 0.55);
        crossPaint.color = Color.lerp(baseReticle, colors.accent, boost * 0.85)!
            .withValues(alpha: alpha);

        canvas.drawLine(Offset(cx - arm, cy), Offset(cx + arm, cy), crossPaint);
        canvas.drawLine(Offset(cx, cy - arm), Offset(cx, cy + arm), crossPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OpticalDepthFieldPainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark ||
      oldDelegate.calmMode != calmMode;
}

/// Choreographed entrance wave for Persuade hero & focal showcase moments
/// (`choreograph` skill: non-uniform delays, `Cubic(0.23, 1, 0.32, 1)`, collapses under reduced motion).
class ChoreographedEntrance extends StatefulWidget {
  const ChoreographedEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 420,
    this.offsetY = 12,
    this.initialScale = 1.0,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;
  final double initialScale;

  @override
  State<ChoreographedEntrance> createState() => _ChoreographedEntranceState();
}

class _ChoreographedEntranceState extends State<ChoreographedEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.durationMs),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _ctrl.value = 1.0;
      return;
    }
    if (widget.delayMs <= 0) {
      _ctrl.forward();
    } else {
      Future<void>.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _ctrl,
      child: widget.child,
      builder: (context, child) {
        final t = HigMotion.easeOut.transform(_ctrl.value);
        final dy = (1.0 - t) * widget.offsetY;
        final sc = widget.initialScale + (1.0 - widget.initialScale) * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: sc == 1.0
                ? child
                : Transform.scale(scale: sc, child: child),
          ),
        );
      },
    );
  }
}

/// Interactive 3D Perspective Tilt wrapper gated strictly to fine mouse pointers
/// (`emil-design-eng` + `animate` Step 7: zero sticky hover tilt on touch devices).
class Tilt3DCard extends StatefulWidget {
  const Tilt3DCard({
    super.key,
    required this.child,
    this.maxTiltDeg = 4.2,
    this.borderRadius = 20,
  });

  final Widget child;
  final double maxTiltDeg;
  final double borderRadius;

  @override
  State<Tilt3DCard> createState() => _Tilt3DCardState();
}

class _Tilt3DCardState extends State<Tilt3DCard> {
  Offset _targetTilt = Offset.zero; // normalized [-1, 1]
  Offset _glarePos = const Offset(0.5, 0.5);
  bool _hovering = false;

  void _updatePointer(PointerHoverEvent e, Size size) {
    if (e.kind != PointerDeviceKind.mouse) return;
    if (size.width <= 0 || size.height <= 0) return;
    final nx = ((e.localPosition.dx / size.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final ny =
        ((e.localPosition.dy / size.height) * 2.0 - 1.0).clamp(-1.0, 1.0);
    setState(() {
      _hovering = true;
      _targetTilt = Offset(nx, ny);
      _glarePos = Offset(
        (e.localPosition.dx / size.width).clamp(0.0, 1.0),
        (e.localPosition.dy / size.height).clamp(0.0, 1.0),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    final maxRad = widget.maxTiltDeg * math.pi / 180.0;
    return MouseRegion(
      onHover: (e) {
        final box = context.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          _updatePointer(e, box.size);
        }
      },
      onExit: (_) => setState(() {
        _hovering = false;
        _targetTilt = Offset.zero;
      }),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween<Offset>(begin: Offset.zero, end: _targetTilt),
        duration: const Duration(milliseconds: 180),
        curve: HigMotion.easeOut,
        builder: (context, tilt, child) {
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..rotateX(-tilt.dy * maxRad)
            ..rotateY(tilt.dx * maxRad);
          return Transform(
            alignment: FractionalOffset.center,
            transform: matrix,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                child!,
                if (_hovering)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          widget.borderRadius,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(
                                _glarePos.dx * 2 - 1,
                                _glarePos.dy * 2 - 1,
                              ),
                              radius: 0.95,
                              colors: [
                                Colors.white.withValues(alpha: 0.11),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Zero-delay pass-through replacing legacy per-card scroll-fade wrappers
/// (per remove-animations: eliminate repeated mount/scroll fades inside Operate & Read apps).
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 8,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) => child;
}

/// Soft Tonal Pill Tag (no harsh wireframe border).
class MonoTag extends StatelessWidget {
  const MonoTag({
    super.key,
    required this.text,
    this.tint,
    this.dotColor,
  });

  final String text;
  final Color? tint;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final fg = tint ?? c.secondaryLabel;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: tint != null ? tint!.withValues(alpha: 0.11) : c.surfaceWell,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 12.8,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean Page Header with friendly human eyebrow & spacious subtitle.
class HigPageHeader extends StatelessWidget {
  const HigPageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: EdgeInsets.only(bottom: isMobile ? 22 : 32),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        runSpacing: 14,
        spacing: 24,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: isMobile ? 28 : 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: isMobile ? -0.8 : -1.1,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: isMobile ? 14.8 : 16.5,
                      height: 1.54,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Borderless Tonal Surface Card Section with soft elevation shadow.
class HigSection extends StatelessWidget {
  const HigSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.padding,
    this.glowColor,
  });

  final String? header;
  final String? footer;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i < children.length - 1) {
        items.add(
          Divider(
            height: 1,
            thickness: 0.8,
            indent: 22,
            endIndent: 22,
            color: c.separator,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              header!,
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 13.8,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.15,
              ),
            ),
          ),
        Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: c.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 10),
            child: Text(
              footer!,
              style: TextStyle(
                color: c.tertiaryLabel,
                fontSize: 13.2,
                height: 1.48,
              ),
            ),
          ),
      ],
    );
  }
}

/// Clean minimal row for structured lists and settings.
class HigRow extends StatelessWidget {
  const HigRow({
    super.key,
    this.icon,
    this.iconTint,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final IconData? icon;
  final Color? iconTint;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final fg = destructive ? c.red : c.label;

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 20,
              color: destructive ? c.red : (iconTint ?? c.secondaryLabel),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
          if (onTap != null && trailing == null)
            Icon(
              CupertinoIcons.chevron_right,
              size: 15,
              color: c.tertiaryLabel,
            ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// Borderless Tonal Metric Summary Card (zero boxy AI outline).
class HigStatCard extends StatefulWidget {
  const HigStatCard({
    super.key,
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    this.numericValue,
    this.decimals = 0,
    this.unit,
    this.caption,
    this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final double? numericValue;
  final int decimals;
  final String? unit;
  final String? caption;
  final VoidCallback? onTap;

  @override
  State<HigStatCard> createState() => _HigStatCardState();
}

class _HigStatCardState extends State<HigStatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Builder(
          builder: (context) {
            final isMobile = MediaQuery.sizeOf(context).width < 600;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              transform: Matrix4.translationValues(
                0,
                (_hovered && widget.onTap != null) ? -2 : 0,
                0,
              ),
              padding: isMobile
                  ? const EdgeInsets.fromLTRB(15, 14, 15, 14)
                  : const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _hovered && widget.onTap != null
                    ? c.cardElevated
                    : c.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: c.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: isMobile ? 12.8 : 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          widget.icon,
                          size: isMobile ? 15.5 : 17,
                          color: widget.tint,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isMobile ? 9 : 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: widget.numericValue != null
                              ? TweenAnimationBuilder<double>(
                                  tween: Tween(
                                    begin: 0,
                                    end: widget.numericValue!,
                                  ),
                                  duration: const Duration(milliseconds: 280),
                                  curve: HigMotion.easeOut,
                                  builder: (_, val, _) => Text(
                                    val.toStringAsFixed(widget.decimals),
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: isMobile ? 25 : 30,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.0,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                )
                              : Text(
                                  widget.value,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: isMobile ? 23 : 27,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.8,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      if (widget.unit != null) ...[
                        const SizedBox(width: 5),
                        Text(
                          widget.unit!,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: isMobile ? 13.5 : 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (widget.caption != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      widget.caption!,
                      maxLines: isMobile ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.tertiaryLabel,
                        fontSize: isMobile ? 12.2 : 13,
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Clean Tonal Action Button (zero harsh wireframe outline).
class HigButton extends StatefulWidget {
  const HigButton({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.onPressed,
    this.secondary = false,
    this.destructive = false,
    this.accentFill = false,
    this.expand = true,
    this.height = 48,
  });

  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool destructive;
  final bool accentFill;
  final bool expand;
  final double height;

  @override
  State<HigButton> createState() => _HigButtonState();
}

class _HigButtonState extends State<HigButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final disabled = widget.onPressed == null;
    final scale = disabled ? 1.0 : (_pressed ? 0.97 : 1.0);

    final Color bg;
    final Color fg;
    Border? border;

    if (disabled) {
      bg = c.tertiaryFill;
      fg = c.tertiaryLabel;
    } else if (widget.destructive) {
      bg = widget.secondary ? c.red.withValues(alpha: 0.12) : c.red;
      fg = widget.secondary ? c.red : Colors.white;
    } else if (widget.secondary) {
      bg = _hovered ? c.cardElevated : c.cardSolid;
      fg = c.label;
      border = Border.all(
        color: _hovered ? c.borderHover : c.separator,
        width: 1.0,
      );
    } else if (widget.accentFill) {
      bg = _hovered ? c.accent.withValues(alpha: 0.90) : c.accent;
      fg = Colors.white;
    } else {
      bg = _hovered ? c.accent.withValues(alpha: 0.90) : c.accent;
      fg = Colors.white;
    }

    if (_focused && !disabled) {
      border = Border.all(color: c.accent, width: 2.0);
    }

    return FocusableActionDetector(
      enabled: !disabled,
      onShowFocusHighlight: (f) => setState(() => _focused = f),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed?.call();
            return null;
          },
        ),
      },
      child: MouseRegion(
        cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          onTapDown: disabled
              ? null
              : (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _pressed = true);
                },
          onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
          onTapCancel: disabled
              ? null
              : () => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: AnimatedScale(
            scale: scale,
            duration: HigMotion.press,
            curve: HigMotion.easeOut,
            child: AnimatedContainer(
              duration: HigMotion.quick,
              curve: HigMotion.easeOut,
              height: widget.height,
              width: widget.expand ? double.infinity : null,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
                border: border,
              ),
              child: Row(
                mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 17, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: 14.8,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                      ),
                    ),
                  ),
                  if (widget.trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    Icon(widget.trailingIcon, size: 16, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean minimal 4-segment Password Strength Meter.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final hasLen = password.length >= 8;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasDigit = password.contains(RegExp(r'[0-9]'));
    final hasSpecial = password.contains(RegExp(r'[^A-Za-z0-9]'));

    final score = [hasLen, hasUpper, hasDigit, hasSpecial]
        .where((v) => v)
        .length;

    final (String label, Color tint) = switch (score) {
      0 || 1 => ('Weak', c.red),
      2 => ('Fair', c.amber),
      3 => ('Good', c.accent),
      _ => ('Strong', c.label),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 4,
                  decoration: BoxDecoration(
                    color: (password.isNotEmpty && i < score)
                        ? tint
                        : c.separator,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              if (i < 3) const SizedBox(width: 6),
            ],
            const SizedBox(width: 10),
            Text(
              password.isEmpty ? 'Strength' : label,
              style: TextStyle(
                color: password.isEmpty ? c.tertiaryLabel : tint,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _ReqDot(label: '8+ chars', met: hasLen),
            _ReqDot(label: 'Uppercase', met: hasUpper),
            _ReqDot(label: 'Number', met: hasDigit),
            _ReqDot(label: 'Symbol', met: hasSpecial),
          ],
        ),
      ],
    );
  }
}

class _ReqDot extends StatelessWidget {
  const _ReqDot({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Text(
      '${met ? "✓" : "•"} $label',
      style: TextStyle(
        color: met ? c.label : c.tertiaryLabel,
        fontSize: 12,
        fontWeight: met ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}

/// Smooth animated cubic Bezier spline graph with optional target line & scale checkup markers.
class AnimatedWeightSplineChart extends StatelessWidget {
  const AnimatedWeightSplineChart({
    super.key,
    required this.values,
    this.labels = const [],
    this.secondaryValues = const [],
    this.targetValue,
    this.startLabel,
    this.endLabel,
    this.emptyMessage = 'No weight measurements recorded yet.',
    this.height = 175,
  });

  final List<double> values;
  final List<String> labels;
  final List<double?> secondaryValues;
  final double? targetValue;
  final String? startLabel;
  final String? endLabel;
  final String emptyMessage;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.tertiaryLabel, fontSize: 14.2),
          ),
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _SplineChartPainter(
              values: values,
              secondaryValues: secondaryValues,
              targetValue: targetValue,
              startLabel: startLabel,
              endLabel: endLabel,
              progress: progress,
              colors: c,
            ),
          ),
        );
      },
    );
  }
}

class _SplineChartPainter extends CustomPainter {
  _SplineChartPainter({
    required this.values,
    required this.secondaryValues,
    required this.targetValue,
    required this.startLabel,
    required this.endLabel,
    required this.progress,
    required this.colors,
  });

  final List<double> values;
  final List<double?> secondaryValues;
  final double? targetValue;
  final String? startLabel;
  final String? endLabel;
  final double progress;
  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final hasXAxisLabels =
        (startLabel != null && startLabel!.isNotEmpty) ||
        (endLabel != null && endLabel!.isNotEmpty);
    const padL = 48.0;
    const padR = 14.0;
    const padT = 16.0;
    final padB = hasXAxisLabels ? 26.0 : 18.0;
    final chartW = math.max(10.0, size.width - padL - padR);
    final chartH = math.max(10.0, size.height - padT - padB);

    final allNums = <double>[
      ...values,
      ?targetValue,
      ...secondaryValues.whereType<double>(),
    ];
    final minV = allNums.reduce(math.min);
    final maxV = allNums.reduce(math.max);
    final span = math.max(6.0, (maxV - minV) * 1.28);
    final baseMin = ((minV + maxV) / 2.0) - span / 2.0;

    final gridPaint = Paint()
      ..color = colors.separator
      ..strokeWidth = 0.8;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3.0;
      final y = padT + chartH * (1.0 - frac);
      canvas.drawLine(
        Offset(padL, y),
        Offset(size.width - padR, y),
        gridPaint,
      );
      final vVal = baseMin + span * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: vVal >= 20 ? vVal.toStringAsFixed(0) : vVal.toStringAsFixed(1),
          style: TextStyle(
            color: colors.tertiaryLabel,
            fontSize: 11.2,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // Optional dashed target-weight line
    if (targetValue != null) {
      final tFrac = ((targetValue! - baseMin) / span).clamp(0.03, 0.97);
      final ty = padT + chartH * (1.0 - tFrac);
      final dashPaint = Paint()
        ..color = colors.amber.withValues(alpha: 0.78)
        ..strokeWidth = 1.4;
      var x = padL;
      final endX = size.width - padR;
      while (x < endX) {
        canvas.drawLine(
          Offset(x, ty),
          Offset(math.min(endX, x + 6.0), ty),
          dashPaint,
        );
        x += 10.0;
      }
      final targetTp = TextPainter(
        text: TextSpan(
          text: 'Target',
          style: TextStyle(
            color: colors.amber,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      targetTp.paint(
        canvas,
        Offset(endX - targetTp.width, math.max(2.0, ty - targetTp.height - 3)),
      );
    }

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final fx = values.length == 1 ? 0.5 : i / (values.length - 1);
      final fy = ((values[i] - baseMin) / span).clamp(0.05, 0.95) * progress;
      pts.add(Offset(padL + fx * chartW, padT + chartH * (1.0 - fy)));
    }

    if (pts.length == 1) {
      canvas.drawCircle(pts.first, 5, Paint()..color = colors.accent);
    } else {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i];
        final p1 = pts[i + 1];
        final midX = (p0.dx + p1.dx) / 2.0;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(path)
        ..lineTo(pts.last.dx, padT + chartH)
        ..lineTo(pts.first.dx, padT + chartH)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.accent.withValues(alpha: 0.16 * progress),
              colors.accent.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(padL, padT, chartW, chartH)),
      );

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = colors.accent,
      );

      for (final pt in pts) {
        canvas.drawCircle(pt, 3.6, Paint()..color = colors.accent);
      }
    }

    // Optional physical scale checkup markers
    for (var i = 0; i < secondaryValues.length && i < values.length; i++) {
      final sv = secondaryValues[i];
      if (sv == null) continue;
      final fx = values.length == 1 ? 0.5 : i / (values.length - 1);
      final fy = ((sv - baseMin) / span).clamp(0.05, 0.95) * progress;
      final sPt = Offset(padL + fx * chartW, padT + chartH * (1.0 - fy));
      canvas.drawCircle(sPt, 5.0, Paint()..color = colors.cardSolid);
      canvas.drawCircle(
        sPt,
        4.2,
        Paint()
          ..color = colors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    if (hasXAxisLabels) {
      if (startLabel != null && startLabel!.isNotEmpty) {
        final sTp = TextPainter(
          text: TextSpan(
            text: startLabel!,
            style: TextStyle(
              color: colors.tertiaryLabel,
              fontSize: 10.8,
              fontWeight: FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        sTp.paint(canvas, Offset(padL, padT + chartH + 6));
      }
      if (endLabel != null && endLabel!.isNotEmpty) {
        final eTp = TextPainter(
          text: TextSpan(
            text: endLabel!,
            style: TextStyle(
              color: colors.tertiaryLabel,
              fontSize: 10.8,
              fontWeight: FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        eTp.paint(
          canvas,
          Offset(size.width - padR - eTp.width, padT + chartH + 6),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SplineChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.values != values ||
      oldDelegate.targetValue != targetValue ||
      oldDelegate.secondaryValues != secondaryValues;
}

class HigBanner extends StatelessWidget {
  const HigBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final tint = isError ? c.red : c.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? CupertinoIcons.exclamationmark_circle
                : CupertinoIcons.checkmark_circle,
            color: tint,
            size: 18,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: c.label, fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class HigLoadingCard extends StatelessWidget {
  const HigLoadingCard({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
      decoration: BoxDecoration(
        color: c.cardSolid,
        borderRadius: BorderRadius.circular(20),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CupertinoActivityIndicator(radius: 13),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: c.label,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Clean Tonal Bento Card — uses surface elevation + soft natural shadow
/// with ZERO boxy wireframe outlines or glowing AI top bars!
class BentoTile extends StatefulWidget {
  const BentoTile({
    super.key,
    this.monoIndex,
    this.eyebrow,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(30),
    this.accentTopRule = false,
    this.recessed = false,
    this.onTap,
  });

  final String? monoIndex;
  final String? eyebrow;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool accentTopRule;
  final bool recessed;
  final VoidCallback? onTap;

  @override
  State<BentoTile> createState() => _BentoTileState();
}

class _BentoTileState extends State<BentoTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final effectivePadding =
        (isNarrow && widget.padding == const EdgeInsets.all(30))
        ? const EdgeInsets.all(18)
        : widget.padding;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: HigMotion.quick,
          curve: HigMotion.easeOut,
          transform: Matrix4.translationValues(
            0,
            (_hovered && widget.onTap != null) ? -2 : 0,
            0,
          ),
          padding: effectivePadding,
          decoration: BoxDecoration(
            color: widget.recessed
                ? c.surfaceWell
                : (_hovered && widget.onTap != null ? c.cardElevated : c.card),
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.recessed ? null : c.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.title != null || widget.trailing != null) ...[
                Builder(
                  builder: (context) {
                    final headerColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.title != null)
                          Text(
                            widget.title!,
                            style: TextStyle(
                              color: c.label,
                              fontSize: isNarrow ? 19.5 : 21.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.45,
                              height: 1.24,
                            ),
                          ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 7),
                          Text(
                            widget.subtitle!,
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: isNarrow ? 14.5 : 15.6,
                              height: 1.54,
                            ),
                          ),
                        ],
                      ],
                    );

                    if (widget.trailing == null) {
                      return headerColumn;
                    }

                    if (isNarrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          headerColumn,
                          const SizedBox(height: 12),
                          widget.trailing!,
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: headerColumn),
                        const SizedBox(width: 12),
                        widget.trailing!,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
              ],
              widget.child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle, Accurate Developer, Dataset & Literature Attribution Modal.
class CreditsModal {
  static const String datasetUrl =
      'https://www.kaggle.com/datasets/sadhliroomyprime/cattle-weight-detection-model-dataset-12k';
  static const String datasetVersionUrl = 'https://www.kaggle.com/dsv/8858637';
  static const String paperCitation =
      'G. Botazzo Rozendo, M. Dadi, A. Franco, A. Lumini, "Cattle weight estimation using 2D side-view images and estimated depth-based 3D modeling," Smart Agricultural Technology, vol. 12, 101099, 2025. doi:10.1016/j.atech.2025.101099';

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return Dialog(
          backgroundColor: c.cardSolid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Credits & Data Attribution',
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'KiloMoo Authorship & Sources',
                              style: TextStyle(
                                color: c.label,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(
                          CupertinoIcons.xmark,
                          size: 18,
                          color: c.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _CreditBlock(
                            index: 'Developer',
                            title: 'Muhammad Talal Khan',
                            body:
                                'End-to-end engineering of KiloMoo: reference-sticker calibration, segmentation & anatomical pose training, 3D depth integration, FastAPI backend, and cross-platform Flutter app.',
                          ),
                          const SizedBox(height: 12),
                          _CreditBlock(
                            index: 'Dataset Attribution · CC BY 4.0',
                            title:
                                'Cattle Weight Detection Model + Dataset (12k~) — Acme AI Ltd.',
                            body:
                                'Original Creator & Publisher: Acme AI Ltd. (www.acmeai.tech), hosted on Kaggle (sadhliroomyprime).\n'
                                'Subset Used: Side-view cattle photographs from Batches B3 (2,603) and B4 (1,945).\n'
                                'License: Creative Commons Attribution 4.0 International (CC BY 4.0).\n'
                                'Source: $datasetUrl',
                            actionLabel: 'Copy Dataset Link',
                            onAction: () async {
                              await Clipboard.setData(
                                const ClipboardData(text: datasetUrl),
                              );
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Dataset URL copied to clipboard.',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          _CreditBlock(
                            index: 'Academic Reference',
                            title: 'Botazzo Rozendo et al. (2025)',
                            body: paperCitation,
                            actionLabel: 'Copy Citation',
                            onAction: () async {
                              await Clipboard.setData(
                                const ClipboardData(text: paperCitation),
                              );
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Citation copied to clipboard.',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: HigButton(
                      label: 'Done',
                      expand: false,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CreditBlock extends StatelessWidget {
  const _CreditBlock({
    required this.index,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final String index;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  index,
                  style: TextStyle(
                    color: c.accent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (actionLabel != null && onAction != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  onPressed: onAction,
                  icon: Icon(
                    CupertinoIcons.doc_on_doc,
                    size: 14,
                    color: c.accent,
                  ),
                  label: Text(
                    actionLabel!,
                    style: TextStyle(
                      color: c.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            body,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 13.5,
              height: 1.52,
            ),
          ),
        ],
      ),
    );
  }
}
