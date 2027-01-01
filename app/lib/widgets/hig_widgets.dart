import 'dart:math' as math;
import 'dart:ui' show ImageFilter, PointerDeviceKind;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/apple_hig.dart';

/// Mobile browsers (especially Chrome Mobile over high-DPR WebGL CanvasKit)
/// pay a steep per-frame framebuffer readback + multi-pass blur penalty whenever
/// `BackdropFilter` sits above scrolling content. Using high-opacity translucent
/// frosted surfaces on mobile Web (< 820 px) preserves the crisp look while
/// eliminating WebGL FBO stalls during touch scrolling.
bool shouldSkipRealtimeBackdropBlur(BuildContext context) {
  return kIsWeb && MediaQuery.sizeOf(context).width < 820;
}

class _RepaintSignal extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// GPU-friendly Antigravity-style Volumetric Cloud-Hue Depth Backdrop.
/// Renders multi-plane soft atmospheric cloud nebulae (sapphire, cerulean, and
/// periwinkle mist) with true scroll-depth parallax and gentle mouse-light drift —
/// zero `+` reticles, zero grid noise, zero spiderweb lines, and zero widget-tree
/// `setState` rebuilds per frame.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.calmMode = false,
    this.scrollController,
  });

  final Widget child;
  final bool calmMode;
  final ScrollController? scrollController;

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
  bool _staticBackdrop = false;

  @override
  void initState() {
    super.initState();
    _repaint = _RepaintSignal();
    _ticker = createTicker(_onTick);
  }

  void _syncTickerState() {
    if (_staticBackdrop) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mq = MediaQuery.of(context);
    final disable = mq.disableAnimations;
    // On mobile screens (< 760 px) or calm dashboard mode, cache the atmospheric
    // cloud hue once inside its RepaintBoundary instead of running a 60-120Hz
    // full-screen WebGL fragment-shader loop during touch scrolling.
    final nextStatic = disable || widget.calmMode || mq.size.width < 760;
    if (disable != _reducedMotion || nextStatic != _staticBackdrop) {
      _reducedMotion = disable;
      _staticBackdrop = nextStatic;
      _syncTickerState();
      _repaint.ping();
    } else {
      _syncTickerState();
    }
  }

  @override
  void didUpdateWidget(covariant AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.calmMode != widget.calmMode) {
      final width = MediaQuery.sizeOf(context).width;
      _staticBackdrop = _reducedMotion || widget.calmMode || width < 760;
      _syncTickerState();
      _repaint.ping();
    }
  }

  void _onTick(Duration elapsed) {
    final nextTime = elapsed.inMicroseconds / 1000000.0;
    final dt = (nextTime - _time).clamp(0.0, 0.05);
    _time = nextTime;
    if (_lastSize == Size.zero) return;

    // Pause idle ambient cloud repaints while actively scrolling so 100% of GPU
    // frame budget goes to smooth 60/120Hz scroll compositing.
    final sc = widget.scrollController;
    if (sc != null && sc.hasClients && sc.position.isScrollingNotifier.value) {
      return;
    }

    final target = _pointer;
    if (target != null) {
      if (!_hasPointer) {
        _smoothPointer = target;
        _hasPointer = true;
      } else {
        final alpha = (dt * 6.5).clamp(0.0, 1.0);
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

  double _currentScrollOffset() {
    final sc = widget.scrollController;
    if (sc != null && sc.hasClients) {
      return sc.offset;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final isMobileViewport = MediaQuery.sizeOf(context).width < 760;
    // Never merge scrollController into full-screen cloud repaints on mobile —
    // keeping `repaint` quiet lets the phone GPU reuse the cached RepaintBoundary texture!
    final mergedRepaint =
        (!isMobileViewport && !widget.calmMode && widget.scrollController != null)
        ? Listenable.merge([_repaint, widget.scrollController!])
        : _repaint;

    if (isMobileViewport) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: c.canvas),
          RepaintBoundary(
            child: CustomPaint(
              painter: _AtmosphericCloudHuePainter(
                timeProvider: () => 0.0,
                scrollProvider: () => 0.0,
                pointerProvider: () => null,
                colors: c,
                calmMode: widget.calmMode,
                repaint: _repaint,
              ),
            ),
          ),
          widget.child,
        ],
      );
    }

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
                    painter: _AtmosphericCloudHuePainter(
                      timeProvider: () => _time,
                      scrollProvider: _currentScrollOffset,
                      pointerProvider: () => _hasPointer ? _smoothPointer : null,
                      colors: c,
                      calmMode: widget.calmMode,
                      repaint: mergedRepaint,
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

class _AtmosphericCloudHuePainter extends CustomPainter {
  _AtmosphericCloudHuePainter({
    required this.timeProvider,
    required this.scrollProvider,
    required this.pointerProvider,
    required this.colors,
    required this.calmMode,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final double Function() timeProvider;
  final double Function() scrollProvider;
  final Offset? Function() pointerProvider;
  final HigColors colors;
  final bool calmMode;

  void _drawSoftCloudCluster({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required Color tint,
    required double alpha,
    required double phase,
    bool singlePass = false,
  }) {
    if (alpha <= 0.002) return;
    if (singlePass) {
      final a = (alpha * 0.96).clamp(0.0, 1.0);
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              tint.withValues(alpha: a),
              tint.withValues(alpha: a * 0.56),
              tint.withValues(alpha: a * 0.18),
              tint.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.34, 0.68, 1.0],
          ).createShader(rect),
      );
      return;
    }
    // Multi-lobed soft cloud cluster (3 overlapping airy circular puffs — zero linear banding!)
    final offsets = <Offset>[
      Offset.zero,
      Offset(radius * 0.28 * math.cos(phase), radius * 0.16 * math.sin(phase)),
      Offset(-radius * 0.24 * math.sin(phase), radius * 0.18 * math.cos(phase)),
    ];
    final scales = <double>[1.0, 0.78, 0.72];
    final weights = <double>[0.52, 0.30, 0.26];

    for (var i = 0; i < 3; i++) {
      final cPt = center + offsets[i];
      final r = radius * scales[i];
      final a = alpha * weights[i];
      final rect = Rect.fromCircle(center: cPt, radius: r);
      canvas.drawCircle(
        cPt,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              tint.withValues(alpha: a),
              tint.withValues(alpha: a * 0.56),
              tint.withValues(alpha: a * 0.18),
              tint.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.34, 0.68, 1.0],
          ).createShader(rect),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final w = size.width;
    final h = size.height;
    final t = timeProvider();
    final scroll = scrollProvider();
    final isMobile = w < 760;
    final ptr = isMobile ? null : pointerProvider();
    final intensity = calmMode ? 0.45 : 1.0;

    final maxDim = math.max(w, h);
    final pxShift = ptr != null ? (ptr.dx - w * 0.5) : 0.0;
    final pyShift = ptr != null ? (ptr.dy - h * 0.5) : 0.0;

    double wrapParallaxY(double baseFrac, double speed) {
      if (isMobile) return h * baseFrac;
      final span = h * 1.5;
      final raw = h * baseFrac - (scroll * speed);
      return ((raw % span) + span) % span - h * 0.25;
    }

    // Soft, clean Antigravity-style atmospheric cloud aurora around the periphery
    // with a subtly deepened blue hue that reads clearly without getting dark.
    // Cloud 1 — Airy Sky-Azure (Upper-Left)
    _drawSoftCloudCluster(
      canvas: canvas,
      center: Offset(
        w * (0.14 + 0.05 * math.sin(t * 0.14)) + pxShift * 0.03,
        wrapParallaxY(0.14 + 0.04 * math.cos(t * 0.12), 0.045) + pyShift * 0.03,
      ),
      radius: maxDim * 0.46,
      tint: colors.isDark ? const Color(0xFF2563EB) : const Color(0xFF2B9FF8),
      alpha: (colors.isDark ? 0.28 : 0.29) * intensity,
      phase: t * 0.16,
      singlePass: isMobile,
    );

    // Cloud 2 — Clean Cobalt-Sapphire (Upper-Right)
    _drawSoftCloudCluster(
      canvas: canvas,
      center: Offset(
        w * (0.87 + 0.04 * math.cos(t * 0.15)) - pxShift * 0.035,
        wrapParallaxY(0.22 + 0.04 * math.sin(t * 0.13), 0.07) - pyShift * 0.03,
      ),
      radius: maxDim * 0.44,
      tint: colors.isDark ? const Color(0xFF0EA5E9) : const Color(0xFF3B82F6),
      alpha: (colors.isDark ? 0.24 : 0.27) * intensity,
      phase: t * 0.14 + 1.5,
      singlePass: isMobile,
    );

    // Cloud 3 — Soft Lavender-Periwinkle Mist (Lower-Left Horizon)
    _drawSoftCloudCluster(
      canvas: canvas,
      center: Offset(
        w * (0.23 + 0.06 * math.sin(t * 0.11 + 1.2)) + pxShift * 0.035,
        wrapParallaxY(0.84 + 0.04 * math.cos(t * 0.14), 0.095) + pyShift * 0.035,
      ),
      radius: maxDim * 0.46,
      tint: colors.isDark ? const Color(0xFF6366F1) : const Color(0xFF818CF8),
      alpha: (colors.isDark ? 0.21 : 0.24) * intensity,
      phase: t * 0.13 + 2.8,
      singlePass: isMobile,
    );

    // Cloud 4 — Warm Airy Rose-Pearl Accent (Lower-Right Drift)
    _drawSoftCloudCluster(
      canvas: canvas,
      center: Offset(
        w * (0.85 + 0.05 * math.cos(t * 0.12 + 0.9)) - pxShift * 0.03,
        wrapParallaxY(0.78 + 0.05 * math.sin(t * 0.14 + 0.7), 0.085) -
            pyShift * 0.03,
      ),
      radius: maxDim * 0.36,
      tint: colors.isDark ? const Color(0xFF4F46E5) : const Color(0xFFD8B4FE),
      alpha: (colors.isDark ? 0.14 : 0.16) * intensity,
      phase: t * 0.12 + 4.1,
      singlePass: isMobile,
    );

    // Center Luminance Veil (Light Mode): keeps text crisp while letting deepened blue clouds breathe
    if (!colors.isDark && !calmMode) {
      final veilCenter = Offset(w * 0.5, h * 0.46);
      final veilR = math.min(w, h) * 0.54;
      canvas.drawCircle(
        veilCenter,
        veilR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.42),
              Colors.white.withValues(alpha: 0.14),
              Colors.white.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(Rect.fromCircle(center: veilCenter, radius: veilR)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AtmosphericCloudHuePainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark ||
      oldDelegate.calmMode != calmMode;
}

/// Restrained Apple Translucent Glass Capsule (`apple-design` §1 & §12).
/// Used strictly on floating 3D stage HUD controls and floating chrome — replaces
/// rainbow traffic-light AI pills with authentic smoked/frosted glass, a 1px
/// specular light rim, and instant `scale(0.97)` pointer-down response.
class AppleGlassCapsule extends StatefulWidget {
  const AppleGlassCapsule({
    super.key,
    required this.label,
    this.icon,
    this.active = false,
    this.darkSurface = false,
    this.showStatusDot = false,
    this.compact = false,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool active;
  final bool darkSurface;
  final bool showStatusDot;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<AppleGlassCapsule> createState() => _AppleGlassCapsuleState();
}

class _AppleGlassCapsuleState extends State<AppleGlassCapsule> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final isDarkGlass = widget.darkSurface || c.isDark;
    final interactive = widget.onTap != null;

    final Color bg;
    final Color borderCol;
    final Color fg;
    final Color iconCol;

    if (isDarkGlass) {
      bg = widget.active
          ? Colors.white.withValues(alpha: _hovered ? 0.26 : 0.22)
          : Colors.white.withValues(alpha: _hovered ? 0.14 : 0.09);
      borderCol = widget.active
          ? Colors.white.withValues(alpha: 0.42)
          : Colors.white.withValues(alpha: 0.17);
      fg = widget.active ? Colors.white : Colors.white.withValues(alpha: 0.84);
      iconCol = widget.active
          ? const Color(0xFF93C5FD)
          : Colors.white.withValues(alpha: 0.72);
    } else {
      bg = widget.active
          ? Colors.white.withValues(alpha: 0.94)
          : Colors.white.withValues(alpha: _hovered ? 0.76 : 0.60);
      borderCol = widget.active
          ? c.accent.withValues(alpha: 0.30)
          : Colors.white.withValues(alpha: 0.85);
      fg = widget.active ? c.label : c.secondaryLabel;
      iconCol = widget.active ? c.accent : c.secondaryLabel;
    }

    final skipBlur = shouldSkipRealtimeBackdropBlur(context);
    final pillBody = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: HigMotion.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 8.8 : 13.0,
        vertical: widget.compact ? 5.5 : 7.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: borderCol, width: 1.0),
        boxShadow: widget.active && !isDarkGlass
            ? [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showStatusDot) ...[
            Container(
              width: 6.0,
              height: 6.0,
              decoration: BoxDecoration(
                color: widget.active
                    ? (isDarkGlass ? const Color(0xFF93C5FD) : c.accent)
                    : (isDarkGlass
                          ? Colors.white.withValues(alpha: 0.36)
                          : c.tertiaryLabel.withValues(alpha: 0.5)),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6.5),
          ] else if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: widget.compact ? 13.0 : 14.0,
              color: iconCol,
            ),
            const SizedBox(width: 6.0),
          ],
          Text(
            widget.label,
            style: TextStyle(
              color: fg,
              fontSize: widget.compact ? 12.0 : 12.8,
              fontWeight: widget.active ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: -0.12,
            ),
          ),
        ],
      ),
    );

    final pill = skipBlur
        ? pillBody
        : ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: pillBody,
            ),
          );

    if (!interactive) return pill;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) {
          setState(() => _hovered = true);
        }
      },
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.965 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: HigMotion.easeOut,
          child: pill,
        ),
      ),
    );
  }
}

/// Floating Bottom-Right "Back to Dashboard" Pill (`apple-design` + HCI wayfinding).
/// Keeps the public Home and Technical Monograph layouts 100% clean and unmutated
/// while giving signed-in users an unmistakable, persistent 1-tap return action.
class FloatingBackToDashboardPill extends StatefulWidget {
  const FloatingBackToDashboardPill({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  State<FloatingBackToDashboardPill> createState() =>
      _FloatingBackToDashboardPillState();
}

class _FloatingBackToDashboardPillState
    extends State<FloatingBackToDashboardPill> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final compact = MediaQuery.sizeOf(context).width < 480;

    return Positioned(
      right: compact ? 14 : 22,
      bottom: compact ? 14 : 22,
      child: SafeArea(
        top: false,
        left: false,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (e) {
            if (e.kind == PointerDeviceKind.mouse) {
              setState(() => _hovered = true);
            }
          },
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: () {
              HapticFeedback.selectionClick();
              widget.onPressed();
            },
            child: AnimatedScale(
              scale: _pressed ? 0.96 : (_hovered ? 1.02 : 1.0),
              duration: const Duration(milliseconds: 120),
              curve: HigMotion.easeOut,
              child: shouldSkipRealtimeBackdropBlur(context)
                  ? AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      curve: HigMotion.easeOut,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 15 : 18,
                        vertical: compact ? 11 : 12,
                      ),
                      decoration: BoxDecoration(
                        color: _hovered ? c.accent : const Color(0xF00F172A),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF0F172A,
                            ).withValues(alpha: 0.28),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            CupertinoIcons.square_grid_2x2_fill,
                            size: 15,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Back to Dashboard',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.15,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            CupertinoIcons.arrow_right,
                            size: 13.5,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          curve: HigMotion.easeOut,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 15 : 18,
                            vertical: compact ? 11 : 12,
                          ),
                          decoration: BoxDecoration(
                            color: _hovered
                                ? c.accent
                                : const Color(0xEB0F172A),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF0F172A,
                                ).withValues(alpha: 0.28),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.square_grid_2x2_fill,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Back to Dashboard',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.15,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                CupertinoIcons.arrow_right,
                                size: 13.5,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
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
