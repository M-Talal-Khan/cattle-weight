import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/apple_hig.dart';
import 'cattle_outline_data.dart';
import 'cow_scan_slider.dart';
import 'hero_bull_3d_data.dart';
import 'hig_widgets.dart';

class _StageRepaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _RepaintSignalAdapter extends _StageRepaint {}

/// Flagship 360-Degree 3D Cattle Stage with 3-Way View Switcher:
/// - `3D Mesh` (closed Gouraud-lit 3D cattle surface + wireframe, full orbit)
/// - `3D Dots` (uniform Poisson-disk 3D point cloud)
/// - `Photo Split` (`CowScanSlider` before/after comparison)
/// With all 9 canonical YOLOv8-pose anatomical landmark names snapped onto
/// the 3D surface and connected via a 1-tap Apple-glass toggle.
class Cattle3DHeroStage extends StatefulWidget {
  const Cattle3DHeroStage({
    super.key,
    this.pageScrollController,
  });

  final ScrollController? pageScrollController;

  @override
  State<Cattle3DHeroStage> createState() => _Cattle3DHeroStageState();
}

class _Cattle3DHeroStageState extends State<Cattle3DHeroStage>
    with TickerProviderStateMixin {
  late final Ticker _ticker;
  late final _StageRepaint _repaint;
  late final AnimationController _skeletonAnim;

  int _mode = 0; // 0 = 3D Mesh, 1 = 3D Dots, 2 = Photo Split
  bool _connectLandmarks = true;
  bool _showGirth = true;
  bool _showSticker = true;
  bool _showWireframe = true;

  double _yaw = 0.34;
  double _pitch = 0.11;
  double _velYaw = 0.0;
  double _velPitch = 0.0;

  bool _dragging = false;
  double _lastInteractionTime = -10.0;
  double _time = 0.0;
  bool _reducedMotion = false;
  bool _inViewport = true;
  bool _pageActivelyScrolling = false;
  ValueNotifier<bool>? _scrollingNotifier;

  @override
  void initState() {
    super.initState();
    _repaint = _RepaintSignalAdapter();
    _skeletonAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: 1.0,
    )..addListener(_repaint.ping);
    _ticker = createTicker(_onTick);
    _attachScrollController(widget.pageScrollController);
  }

  @override
  void didUpdateWidget(covariant Cattle3DHeroStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageScrollController != widget.pageScrollController) {
      _detachScrollController(oldWidget.pageScrollController);
      _attachScrollController(widget.pageScrollController);
    }
  }

  void _attachScrollController(ScrollController? sc) {
    if (sc == null) return;
    sc.addListener(_onPageScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bindScrollingNotifier(sc);
      _checkViewportVisibility();
    });
  }

  void _detachScrollController(ScrollController? sc) {
    sc?.removeListener(_onPageScroll);
    _scrollingNotifier?.removeListener(_onPageScrollingStateChanged);
    _scrollingNotifier = null;
  }

  void _bindScrollingNotifier(ScrollController sc) {
    if (!sc.hasClients) return;
    final notifier = sc.position.isScrollingNotifier;
    if (_scrollingNotifier == notifier) return;
    _scrollingNotifier?.removeListener(_onPageScrollingStateChanged);
    _scrollingNotifier = notifier;
    notifier.addListener(_onPageScrollingStateChanged);
  }

  void _onPageScrollingStateChanged() {
    if (!mounted) return;
    final scrolling = _scrollingNotifier?.value ?? false;
    if (scrolling != _pageActivelyScrolling) {
      _pageActivelyScrolling = scrolling;
      if (!scrolling) {
        _checkViewportVisibility();
      }
      _syncTicker();
    }
  }

  void _onPageScroll() {
    final sc = widget.pageScrollController;
    if (sc != null && _scrollingNotifier == null && sc.hasClients) {
      _bindScrollingNotifier(sc);
    }
    _checkViewportVisibility();
  }

  void _checkViewportVisibility() {
    if (!mounted) return;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;
    final viewportH = MediaQuery.maybeSizeOf(context)?.height ?? 900.0;
    final topY = ro.localToGlobal(Offset.zero).dy;
    final bottomY = topY + ro.size.height;
    final visible = bottomY > -80.0 && topY < viewportH + 80.0;
    if (visible != _inViewport) {
      _inViewport = visible;
      _syncTicker();
    }
  }

  void _syncTicker() {
    final shouldRun =
        !_reducedMotion &&
        _mode != 2 &&
        _inViewport &&
        (_dragging || !_pageActivelyScrolling);
    if (shouldRun) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      if (_ticker.isActive) _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.of(context).disableAnimations;
    if (disable != _reducedMotion) {
      _reducedMotion = disable;
    }
    _syncTicker();
    if (_reducedMotion) {
      _repaint.ping();
    }
  }

  void _onTick(Duration elapsed) {
    final nextTime = elapsed.inMicroseconds / 1000000.0;
    final dt = (nextTime - _time).clamp(0.0, 0.05);
    _time = nextTime;
    if (_mode == 2) return;

    if (!_dragging) {
      if (_velYaw.abs() > 0.002 || _velPitch.abs() > 0.002) {
        _yaw += _velYaw * dt;
        _pitch += _velPitch * dt;
        _pitch = _pitch.clamp(-0.34, 0.42);
        final decay = math.pow(0.032, dt).toDouble();
        _velYaw *= decay;
        _velPitch *= decay;
      } else if (_time - _lastInteractionTime > 2.5) {
        // Wrap the free 360-degree yaw so the idle spring takes the short way home
        _yaw = math.atan2(math.sin(_yaw), math.cos(_yaw));
        final targetYaw = 0.05 + 0.38 * math.sin(_time * 0.46);
        final targetPitch = 0.11 + 0.048 * math.cos(_time * 0.35);
        final springStep = (dt * 2.3).clamp(0.0, 1.0);
        _yaw += (targetYaw - _yaw) * springStep;
        _pitch += (targetPitch - _pitch) * springStep;
      }
    }
    _repaint.ping();
  }

  void _toggleConnectLandmarks() {
    setState(() => _connectLandmarks = !_connectLandmarks);
    if (_connectLandmarks) {
      _skeletonAnim.forward();
    } else {
      _skeletonAnim.reverse();
    }
  }

  void _resetOrbit() {
    _velYaw = 0;
    _velPitch = 0;
    _yaw = 0.34;
    _pitch = 0.11;
    _lastInteractionTime = -10.0;
    _repaint.ping();
  }

  @override
  void dispose() {
    _detachScrollController(widget.pageScrollController);
    _ticker.dispose();
    _skeletonAnim.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final viewportW = MediaQuery.sizeOf(context).width;
    final isDesktop = viewportW >= 860;
    final compact = viewportW < 720;
    final is3D = _mode != 2;

    final skipBlur = shouldSkipRealtimeBackdropBlur(context);
    final modeSwitcherInner = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: compact
            ? (c.isDark ? const Color(0xFF1D2433) : const Color(0xFFF0F4FA))
            : const Color(0xBF0F172A),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: compact
              ? c.separator
              : Colors.white.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GlassSegmentTab(
            icon: CupertinoIcons.cube_fill,
            label: compact ? 'Mesh' : '3D Mesh',
            active: _mode == 0,
            compact: compact,
            lightSurface: compact && !c.isDark,
            onTap: () {
              setState(() => _mode = 0);
              _syncTicker();
              _repaint.ping();
            },
          ),
          _GlassSegmentTab(
            icon: CupertinoIcons.circle_grid_3x3_fill,
            label: compact ? 'Dots' : '3D Dots',
            active: _mode == 1,
            compact: compact,
            lightSurface: compact && !c.isDark,
            onTap: () {
              setState(() => _mode = 1);
              _syncTicker();
              _repaint.ping();
            },
          ),
          _GlassSegmentTab(
            icon: CupertinoIcons.slider_horizontal_3,
            label: compact ? 'Split' : 'Photo Split',
            active: _mode == 2,
            compact: compact,
            lightSurface: compact && !c.isDark,
            onTap: () {
              setState(() => _mode = 2);
              _syncTicker();
            },
          ),
        ],
      ),
    );
    final modeSwitcher = skipBlur
        ? modeSwitcherInner
        : ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: modeSwitcherInner,
            ),
          );

    final layerToggles = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppleGlassCapsule(
            label: compact ? '9 Landmarks' : 'Connect 9 Landmarks',
            icon: CupertinoIcons.circle_grid_hex,
            active: _connectLandmarks,
            darkSurface: !compact || c.isDark,
            compact: compact,
            onTap: _toggleConnectLandmarks,
          ),
          SizedBox(width: compact ? 5 : 6),
          AppleGlassCapsule(
            label: compact ? 'Girth' : '3D Girth & Length',
            showStatusDot: true,
            active: _showGirth,
            darkSurface: !compact || c.isDark,
            compact: compact,
            onTap: () {
              setState(() => _showGirth = !_showGirth);
              _repaint.ping();
            },
          ),
          SizedBox(width: compact ? 5 : 6),
          AppleGlassCapsule(
            label: compact ? 'Sticker' : '20 cm Sticker',
            showStatusDot: true,
            active: _showSticker,
            darkSurface: !compact || c.isDark,
            compact: compact,
            onTap: () {
              setState(() => _showSticker = !_showSticker);
              _repaint.ping();
            },
          ),
          if (_mode == 0) ...[
            SizedBox(width: compact ? 5 : 6),
            AppleGlassCapsule(
              label: compact ? 'Grid' : 'Mesh Grid',
              showStatusDot: true,
              active: _showWireframe,
              darkSurface: !compact || c.isDark,
              compact: compact,
              onTap: () {
                setState(() => _showWireframe = !_showWireframe);
                _repaint.ping();
              },
            ),
          ],
        ],
      ),
    );

    final stageViewport = IndexedStack(
      index: _mode == 2 ? 1 : 0,
      children: [
        _build3DMeshViewport(isDesktop: isDesktop, compact: compact),
        const CowScanSlider(),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isDesktop ? 12 : 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(isDesktop ? 22 : 18),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) ...[
            // Mobile: Place mode switcher & Reset ABOVE the 3D canvas so ZERO buttons cover the cow!
            Row(
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: modeSwitcher,
                  ),
                ),
                if (is3D) ...[
                  const SizedBox(width: 6),
                  AppleGlassCapsule(
                    label: 'Reset',
                    icon: CupertinoIcons.arrow_counterclockwise,
                    darkSurface: c.isDark,
                    compact: true,
                    onTap: _resetOrbit,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            stageViewport,
            if (is3D) ...[
              const SizedBox(height: 9),
              Center(child: layerToggles),
            ],
          ] else
            Stack(
              children: [
                stageViewport,

                // Top-Left Smoked Apple-Glass 3-Way Mode Switcher (3D Mesh | 3D Dots | Photo Split)
                Positioned(
                  top: 12,
                  left: 12,
                  child: modeSwitcher,
                ),

                // Top-Right Smoked Apple-Glass Reset Pill
                if (is3D)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: AppleGlassCapsule(
                      label: 'Reset Angle',
                      icon: CupertinoIcons.arrow_counterclockwise,
                      darkSurface: true,
                      compact: true,
                      onTap: _resetOrbit,
                    ),
                  ),

                // Bottom Floating Smoked Apple-Glass Layer Dock
                if (is3D)
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 10,
                    child: Center(child: layerToggles),
                  ),
              ],
            ),

          const SizedBox(height: 11),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                Text(
                  _mode == 2
                      ? 'Drag the handle across the bull to compare original photo and automatic body + sticker lock.'
                      : (_mode == 1
                            ? 'Drag to spin the 3D bull point cloud a full 360° with the connected 9-landmark rig.'
                            : 'Drag to spin the 3D bull mesh a full 360° with the connected 9-point rig.'),
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _metricSpan(
                      c,
                      _mode == 1
                          ? _fmtCount(HeroBull3DData.dotIndices.length)
                          : _fmtCount(HeroBull3DData.triangleCount),
                      _mode == 1 ? '3D dots' : '3D tris',
                    ),
                    _dot(c),
                    _metricSpan(c, '4,548', 'photos'),
                    _dot(c),
                    _metricSpan(c, '98%', 'lock rate'),
                    _dot(c),
                    _metricSpan(c, '5', 'units'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _build3DMeshViewport({
    required bool isDesktop,
    required bool compact,
  }) {
    return AspectRatio(
      aspectRatio: 4.0 / 3.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: MouseRegion(
          cursor: _dragging
              ? SystemMouseCursors.grabbing
              : SystemMouseCursors.grab,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) {
              _dragging = true;
              _velYaw = 0;
              _velPitch = 0;
              _lastInteractionTime = _time;
              _syncTicker();
            },
            onPanUpdate: (d) {
              _yaw += d.delta.dx * 0.0072;
              _pitch = (_pitch + d.delta.dy * 0.0052).clamp(-0.34, 0.42);
              _lastInteractionTime = _time;
              _repaint.ping();
            },
            onPanEnd: (d) {
              _dragging = false;
              _velYaw = (d.velocity.pixelsPerSecond.dx * 0.0019).clamp(
                -2.8,
                2.8,
              );
              _velPitch = (d.velocity.pixelsPerSecond.dy * 0.0012).clamp(
                -1.6,
                1.6,
              );
              _lastInteractionTime = _time;
              _syncTicker();
            },
            onPanCancel: () {
              _dragging = false;
              _lastInteractionTime = _time;
              _syncTicker();
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _Bull3DMeshPainter(
                  yawProvider: () => _yaw,
                  pitchProvider: () => _pitch,
                  timeProvider: () => _time,
                  skeletonProgressProvider: () =>
                      HigMotion.easeOut.transform(_skeletonAnim.value),
                  dotsMode: _mode == 1,
                  showGirth: _showGirth,
                  showSticker: _showSticker,
                  showWireframe: _showWireframe,
                  repaint: _repaint,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metricSpan(HigColors c, String val, String label) => RichText(
    text: TextSpan(
      children: [
        TextSpan(
          text: '$val ',
          style: TextStyle(
            color: c.label,
            fontSize: 13.2,
            fontWeight: FontWeight.w800,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
        TextSpan(
          text: label,
          style: TextStyle(color: c.secondaryLabel, fontSize: 12.8),
        ),
      ],
    ),
  );

  Widget _dot(HigColors c) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 7),
    child: Text('·', style: TextStyle(color: c.tertiaryLabel)),
  );

  static String _fmtCount(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

class _GlassSegmentTab extends StatelessWidget {
  const _GlassSegmentTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.compact,
    required this.onTap,
    this.lightSurface = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool compact;
  final bool lightSurface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final activeBg = lightSurface
        ? Colors.white
        : Colors.white.withValues(alpha: 0.22);
    final activeFg = lightSurface ? c.label : Colors.white;
    final idleFg = lightSurface
        ? c.secondaryLabel
        : Colors.white.withValues(alpha: 0.72);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: HigMotion.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 11.5,
            vertical: compact ? 5.6 : 6.2,
          ),
          decoration: BoxDecoration(
            color: active ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            boxShadow: active && lightSurface
                ? [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: compact ? 12.2 : 13.0,
                color: active ? (lightSurface ? c.accent : activeFg) : idleFg,
              ),
              const SizedBox(width: 5.0),
              Text(
                label,
                style: TextStyle(
                  color: active ? activeFg : idleFg,
                  fontSize: compact ? 12.0 : 12.4,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bull3DMeshPainter extends CustomPainter {
  _Bull3DMeshPainter({
    required this.yawProvider,
    required this.pitchProvider,
    required this.timeProvider,
    required this.skeletonProgressProvider,
    required this.dotsMode,
    required this.showGirth,
    required this.showSticker,
    required this.showWireframe,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final double Function() yawProvider;
  final double Function() pitchProvider;
  final double Function() timeProvider;
  final double Function() skeletonProgressProvider;
  final bool dotsMode;
  final bool showGirth;
  final bool showSticker;
  final bool showWireframe;

  static const int _vCount = HeroBull3DData.vertexCount;
  static const int _tCount = HeroBull3DData.triangleCount;

  static final Float64List _sx = Float64List(_vCount);
  static final Float64List _sy = Float64List(_vCount);
  static final Float64List _rz = Float64List(_vCount);
  static final Float64List _rnz = Float64List(_vCount);
  static final Int32List _vColor = Int32List(_vCount);
  static final Float64List _triDepth = Float64List(_tCount);
  static final Int32List _visTriIdx = Int32List(_tCount);
  static final List<int> _sortBuf = List<int>.filled(_tCount, 0);
  static final Float32List _posBuf = Float32List(_tCount * 6);
  static final Int32List _colBuf = Int32List(_tCount * 3);
  static final Float32List _wireBuf = Float32List(
    (HeroBull3DData.wireframeEdges.length ~/ 2) * 4,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final bgRect = Offset.zero & size;
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A0F1A), Color(0xFF111B2E), Color(0xFF0B1220)],
        ).createShader(bgRect),
    );

    final isCompact = w < 520;
    final center = Offset(w * 0.50, h * (isCompact ? 0.47 : 0.485));
    final glowRad = math.min(w, h) * 0.66;
    canvas.drawCircle(
      center,
      glowRad,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF2563EB).withValues(alpha: 0.22),
            const Color(0xFF38BDF8).withValues(alpha: 0.07),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowRad)),
    );

    final yaw = yawProvider();
    final pitch = pitchProvider();
    final t = timeProvider();
    final skelProg = skeletonProgressProvider();

    final cy = math.cos(yaw);
    final sy = math.sin(yaw);
    final cp = math.cos(pitch);
    final sp = math.sin(pitch);

    final modelScale = isCompact
        ? math.min(w * 0.39, h * 0.50)
        : math.min(w * 0.355, h * 0.425);
    const camDist = 2.68;

    Offset project3D(double x, double y, double z) {
      final rx = x * cy + z * sy;
      final rz = -x * sy + z * cy;
      final ry = y * cp - rz * sp;
      final rz2 = y * sp + rz * cp;
      final persp = camDist / (camDist - rz2).clamp(0.6, 10.0);
      return Offset(
        center.dx + rx * modelScale * persp,
        center.dy + ry * modelScale * persp,
      );
    }

    double projectDepth(double x, double y, double z) {
      final rz = -x * sy + z * cy;
      return y * sp + rz * cp;
    }

    // Studio calibration floor + soft contact shadow under all 4 separated hooves
    const floorY = 0.695;
    final shadowA = project3D(-0.68, floorY, 0.0);
    final shadowB = project3D(0.84, floorY, 0.0);
    final shadowCenter = Offset.lerp(shadowA, shadowB, 0.5)!;
    final shadowRx = (shadowB.dx - shadowA.dx).abs() * 0.64 + 38.0;
    canvas.save();
    canvas.translate(shadowCenter.dx, shadowCenter.dy);
    canvas.scale(1.0, 0.22);
    canvas.drawCircle(
      Offset.zero,
      shadowRx,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.black.withValues(alpha: 0.45), Colors.transparent],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: shadowRx)),
    );
    canvas.restore();

    final gridPaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.09)
      ..strokeWidth = 0.9;
    for (var i = -5; i <= 5; i++) {
      final gx = i * 0.24;
      canvas.drawLine(
        project3D(gx, floorY, -0.72),
        project3D(gx, floorY, 0.72),
        gridPaint,
      );
    }
    for (var j = -3; j <= 3; j++) {
      final gz = j * 0.24;
      canvas.drawLine(
        project3D(-1.20, floorY, gz),
        project3D(1.20, floorY, gz),
        gridPaint,
      );
    }

    // Rear half of 3D Heart-Girth Ribbon BEFORE bull body (true 3D occlusion!)
    if (showGirth) {
      _drawSurfaceGirthHalf(
        canvas: canvas,
        project3D: project3D,
        projectDepth: projectDepth,
        frontHalf: false,
      );
    }

    // Transform & Light all 3,906 Vertices
    const verts = HeroBull3DData.packedVertices;
    const lx = -0.34;
    const ly = -0.52;
    const lz = 0.783;
    final scanX = -1.35 + ((t * 0.42) % 2.70);

    for (var i = 0; i < _vCount; i++) {
      final base = i * 7;
      final vx = verts[base] * 0.001;
      final vy = verts[base + 1] * 0.001;
      final vz = verts[base + 2] * 0.001;

      final rx = vx * cy + vz * sy;
      final rz1 = -vx * sy + vz * cy;
      final ry = vy * cp - rz1 * sp;
      final rz2 = vy * sp + rz1 * cp;
      final persp = camDist / (camDist - rz2).clamp(0.6, 10.0);

      _sx[i] = center.dx + rx * modelScale * persp;
      _sy[i] = center.dy + ry * modelScale * persp;
      _rz[i] = rz2;

      final nx = verts[base + 3] * 0.001;
      final ny = verts[base + 4] * 0.001;
      final nz = verts[base + 5] * 0.001;
      final rnx = nx * cy + nz * sy;
      final rnz1 = -nx * sy + nz * cy;
      final rny = ny * cp - rnz1 * sp;
      final rnz2 = ny * sp + rnz1 * cp;
      _rnz[i] = rnz2;

      final ndotl = math.max(0.0, rnx * lx + rny * ly + rnz2 * lz);
      final bounce = math.max(0.0, rny * 0.55 + 0.45) * 0.16;
      final viewZ = rnz2.clamp(0.0, 1.0);
      final hoofFade = (1.0 - ((vy - 0.46) / 0.16)).clamp(0.10, 1.0);
      final fresnel = (1.0 - viewZ) * (1.0 - viewZ) * hoofFade;

      final lit = 0.40 + 0.68 * ndotl + bounce;
      final rgb = verts[base + 6];
      final br = (rgb >> 16) & 255;
      final bg = (rgb >> 8) & 255;
      final bb = rgb & 255;

      var scanBoost = 0.0;
      final dScan = (vx - scanX).abs();
      if (dScan < 0.11) {
        scanBoost = (1.0 - dScan / 0.11) * 0.16;
      }

      final cr = (br * lit + fresnel * 24.0 + scanBoost * 105.0)
          .round()
          .clamp(0, 255);
      final cg = (bg * lit + fresnel * 62.0 + scanBoost * 165.0)
          .round()
          .clamp(0, 255);
      final cb = (bb * lit + fresnel * 124.0 + scanBoost * 225.0)
          .round()
          .clamp(0, 255);

      _vColor[i] = (0xFF << 24) | (cr << 16) | (cg << 8) | cb;
    }

    if (dotsMode) {
      // Render Uniform 3D Volumetric Point Cloud (`3D Dots` mode)
      const dotIdx = HeroBull3DData.dotIndices;
      final sortedDots = List<int>.from(dotIdx)
        ..sort((a, b) => _rz[a].compareTo(_rz[b]));
      final ptPaint = Paint()..style = PaintingStyle.fill;
      final frontBaseRad = isCompact ? 1.85 : 2.35;
      final backBaseRad = isCompact ? 1.3 : 1.65;

      for (var k = 0; k < sortedDots.length; k++) {
        final vi = sortedDots[k];
        final isBack = _rnz[vi] < -0.08;
        final argb = _vColor[vi];
        final cr = (argb >> 16) & 255;
        final cg = (argb >> 8) & 255;
        final cb = argb & 255;

        // Luminous Depth-Pro cyan-sapphire optical blend for 3D Dots mode
        final dr = ((cr * 0.46) + 46).round().clamp(0, 255);
        final dg = ((cg * 0.46) + 122).round().clamp(0, 255);
        final db = ((cb * 0.42) + 148).round().clamp(0, 255);

        if (isBack) {
          ptPaint.color = Color.fromARGB(115, dr ~/ 2, dg ~/ 2, (db * 3) ~/ 5);
          canvas.drawCircle(Offset(_sx[vi], _sy[vi]), backBaseRad, ptPaint);
        } else {
          ptPaint.color = Color.fromARGB(242, dr, dg, db);
          canvas.drawCircle(Offset(_sx[vi], _sy[vi]), frontBaseRad, ptPaint);
        }
      }
    } else {
      // Render Watertight 7,874-Triangle Gouraud-Shaded 3D Mesh (`3D Mesh` mode!)
      const tris = HeroBull3DData.triangles;
      var visCount = 0;
      for (var ti = 0; ti < _tCount; ti++) {
        final tb = ti * 3;
        final i0 = tris[tb];
        final i1 = tris[tb + 1];
        final i2 = tris[tb + 2];

        final cross2d =
            (_sx[i1] - _sx[i0]) * (_sy[i2] - _sy[i0]) -
            (_sy[i1] - _sy[i0]) * (_sx[i2] - _sx[i0]);
        if (cross2d <= 0.0) continue;

        _triDepth[ti] = (_rz[i0] + _rz[i1] + _rz[i2]) * 0.3333333;
        _visTriIdx[visCount++] = ti;
      }

      for (var k = 0; k < visCount; k++) {
        _sortBuf[k] = _visTriIdx[k];
      }
      final activeSlice = _sortBuf.sublist(0, visCount)
        ..sort((a, b) => _triDepth[a].compareTo(_triDepth[b]));

      for (var k = 0; k < visCount; k++) {
        final ti = activeSlice[k];
        final tb = ti * 3;
        final i0 = tris[tb];
        final i1 = tris[tb + 1];
        final i2 = tris[tb + 2];

        final pBase = k * 6;
        _posBuf[pBase] = _sx[i0];
        _posBuf[pBase + 1] = _sy[i0];
        _posBuf[pBase + 2] = _sx[i1];
        _posBuf[pBase + 3] = _sy[i1];
        _posBuf[pBase + 4] = _sx[i2];
        _posBuf[pBase + 5] = _sy[i2];

        final cBase = k * 3;
        _colBuf[cBase] = _vColor[i0];
        _colBuf[cBase + 1] = _vColor[i1];
        _colBuf[cBase + 2] = _vColor[i2];
      }

      if (visCount > 0) {
        final gpuVertices = ui.Vertices.raw(
          ui.VertexMode.triangles,
          Float32List.sublistView(_posBuf, 0, visCount * 6),
          colors: Int32List.sublistView(_colBuf, 0, visCount * 3),
        );
        canvas.drawVertices(gpuVertices, BlendMode.dst, Paint());
      }

      if (showWireframe) {
        const edges = HeroBull3DData.wireframeEdges;
        final edgeCount = edges.length ~/ 2;
        var wLen = 0;
        for (var ei = 0; ei < edgeCount; ei++) {
          final u = edges[ei * 2];
          final v = edges[ei * 2 + 1];
          if (_rnz[u] > 0.06 && _rnz[v] > 0.06) {
            _wireBuf[wLen++] = _sx[u];
            _wireBuf[wLen++] = _sy[u];
            _wireBuf[wLen++] = _sx[v];
            _wireBuf[wLen++] = _sy[v];
          }
        }
        if (wLen > 0) {
          canvas.drawRawPoints(
            ui.PointMode.lines,
            Float32List.sublistView(_wireBuf, 0, wLen),
            Paint()
              ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.14)
              ..strokeWidth = 0.65,
          );
        }
      }
    }

    // Front Half of Surface-Hugging 3D Heart-Girth Loop
    final kps = HeroBull3DData.keypoints;
    if (showGirth) {
      _drawSurfaceGirthHalf(
        canvas: canvas,
        project3D: project3D,
        projectDepth: projectDepth,
        frontHalf: true,
      );
    }

    // Near-side overlays (sticker, landmarks, HUD tags) fade out as the free
    // 360-degree orbit turns the far flank toward the camera.
    final nearVis = ((math.cos(yaw) - 0.06) / 0.30).clamp(0.0, 1.0);
    if (nearVis <= 0.01) return;
    final layered = nearVis < 0.99;
    if (layered) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(255, 255, 255, nearVis),
      );
    }

    // Surface-Conforming 3D 20 cm Yellow Reference Sticker Disc & Normal
    Offset? stickerCenter2D;
    if (showSticker) {
      const disc = HeroBull3DData.stickerDiscXYZ;
      final discPath = Path();
      final segs = disc.length ~/ 3;
      for (var s = 0; s < segs; s++) {
        final pt = project3D(disc[s * 3], disc[s * 3 + 1], disc[s * 3 + 2]);
        if (s == 0) {
          discPath.moveTo(pt.dx, pt.dy);
        } else {
          discPath.lineTo(pt.dx, pt.dy);
        }
      }
      discPath.close();
      canvas.drawPath(
        discPath,
        Paint()
          ..color = const Color(0xFFFACC15).withValues(alpha: 0.90)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        discPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.86)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      const sc = HeroBull3DData.stickerCenter;
      const sn = HeroBull3DData.stickerNormal;
      final pCenter = project3D(sc[0], sc[1], sc[2]);
      final pNormal = project3D(
        sc[0] + sn[0] * 0.10,
        sc[1] + sn[1] * 0.10,
        sc[2] + sn[2] * 0.10,
      );
      canvas.drawLine(
        pCenter,
        pNormal,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.78)
          ..strokeWidth = 1.4,
      );
      canvas.drawCircle(pNormal, 2.4, Paint()..color = Colors.white);
      stickerCenter2D = pCenter;
    }

    // Connected 9-Landmark 3D Anatomical Skeleton (100% locked ON the 3D bull surface!)
    final projectedKps = <String, Offset>{};
    for (final entry in kps.entries) {
      final v = entry.value;
      projectedKps[entry.key] = project3D(v[0], v[1], v[2] + 0.006);
    }

    if (skelProg > 0.005) {
      for (final (kpA, kpB, tier) in HeroBull3DData.landmarkEdges) {
        final pA = projectedKps[kpA];
        final pB = projectedKps[kpB];
        if (pA == null || pB == null) continue;
        final pEnd = Offset.lerp(pA, pB, skelProg)!;

        final strokeW = tier == 2 ? 2.2 : (tier == 1 ? 1.65 : 1.15);
        final lineCol = tier == 2
            ? const Color(0xFF93C5FD).withValues(alpha: 0.94)
            : (tier == 1
                  ? Colors.white.withValues(alpha: 0.78)
                  : Colors.white.withValues(alpha: 0.38));

        canvas.drawLine(
          pA,
          pEnd,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.44 * skelProg)
            ..strokeWidth = strokeW + 1.8
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          pA,
          pEnd,
          Paint()
            ..color = lineCol
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round,
        );
      }
    } else if (showGirth) {
      final pSh = projectedKps['shoulder_bone'];
      final pPn = projectedKps['pin_bone'];
      if (pSh != null && pPn != null) {
        canvas.drawLine(
          pSh,
          pPn,
          Paint()
            ..color = const Color(0xFF93C5FD).withValues(alpha: 0.86)
            ..strokeWidth = 2.1
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    for (final pt in projectedKps.values) {
      canvas.drawCircle(pt, 5.2, Paint()..color = const Color(0x880F172A));
      canvas.drawCircle(pt, 3.6, Paint()..color = const Color(0xFF7DD3FC));
      canvas.drawCircle(
        pt,
        3.6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25,
      );
    }

    Offset clampHud(Offset p) => Offset(
      p.dx.clamp(54.0, w - 54.0),
      isCompact ? p.dy.clamp(22.0, h - 22.0) : p.dy.clamp(56.0, h - 58.0),
    );

    if (showGirth) {
      final pTop = projectedKps['front_girth_top'];
      if (pTop != null) {
        _drawSmokedGlassTag(
          canvas,
          isCompact ? 'Heart Girth' : '3D Heart Girth',
          clampHud(pTop + Offset(isCompact ? -18 : 0, isCompact ? -22 : -24)),
          anchor: pTop,
          accentDot: const Color(0xFFFBBF24),
        );
      }
      final pSh = projectedKps['shoulder_bone'];
      final pPn = projectedKps['pin_bone'];
      if (pSh != null && pPn != null) {
        final midBody = Offset.lerp(pSh, pPn, 0.24)!;
        _drawSmokedGlassTag(
          canvas,
          isCompact ? 'Length' : 'Body Length',
          clampHud(
            midBody + Offset(isCompact ? -28 : -10, isCompact ? 34 : 28),
          ),
          anchor: midBody,
          accentDot: const Color(0xFF93C5FD),
        );
      }
    }
    if (showSticker && stickerCenter2D != null) {
      _drawSmokedGlassTag(
        canvas,
        '20 cm Sticker',
        clampHud(
          stickerCenter2D +
              Offset(isCompact ? 26 : 16, isCompact ? -76 : -44),
        ),
        anchor: stickerCenter2D,
        accentDot: const Color(0xFFFACC15),
      );
    }
    if (layered) canvas.restore();
  }

  void _drawSurfaceGirthHalf({
    required Canvas canvas,
    required Offset Function(double, double, double) project3D,
    required double Function(double, double, double) projectDepth,
    required bool frontHalf,
  }) {
    const ring = HeroBull3DData.girthRingXYZ;
    final count = ring.length ~/ 3;
    if (count < 4) return;

    final fgTop = HeroBull3DData.keypoints['front_girth_top'];
    final fgBot = HeroBull3DData.keypoints['front_girth_bottom'];
    final gx = fgTop != null && fgBot != null
        ? 0.5 * (fgTop[0] + fgBot[0])
        : 0.0;
    final gy = fgTop != null && fgBot != null
        ? 0.5 * (fgTop[1] + fgBot[1])
        : -0.2;
    final centerDepth = projectDepth(gx, gy, 0.0);

    final solidPaint = Paint()
      ..color = const Color(0xFFFBBF24)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.48)
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round;
    final backPaint = Paint()
      ..color = const Color(0xFFFBBF24).withValues(alpha: 0.36)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    Offset? prevPt;
    for (var i = 0; i <= count; i++) {
      final idx = (i % count) * 3;
      final rx = ring[idx];
      final ry = ring[idx + 1];
      final rz = ring[idx + 2];
      final d = projectDepth(rx, ry, rz);
      final pt = project3D(rx, ry, rz);
      final isFront = d >= centerDepth;

      if (prevPt != null) {
        if (frontHalf && isFront) {
          canvas.drawLine(prevPt, pt, shadowPaint);
          canvas.drawLine(prevPt, pt, solidPaint);
        } else if (!frontHalf && !isFront && i.isEven) {
          canvas.drawLine(prevPt, pt, backPaint);
        }
      }
      prevPt = pt;
    }
  }

  void _drawSmokedGlassTag(
    Canvas canvas,
    String text,
    Offset pos, {
    required Offset anchor,
    required Color accentDot,
  }) {
    canvas.drawLine(
      anchor,
      pos,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..strokeWidth = 1.0,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.0,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final tagW = tp.width + 24.0;
    final tagH = tp.height + 8.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: pos, width: tagW, height: tagH),
      const Radius.circular(99),
    );

    canvas.drawRRect(rect, Paint()..color = const Color(0xBD0F172A));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    canvas.drawCircle(
      Offset(pos.dx - tagW * 0.5 + 9.5, pos.dy),
      2.6,
      Paint()..color = accentDot,
    );
    tp.paint(
      canvas,
      Offset(pos.dx - tagW * 0.5 + 16.0, pos.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _Bull3DMeshPainter oldDelegate) =>
      oldDelegate.dotsMode != dotsMode ||
      oldDelegate.showGirth != showGirth ||
      oldDelegate.showSticker != showSticker ||
      oldDelegate.showWireframe != showWireframe;
}

/// HCI-Compliant 4-Step Interactive 3D Vision Stack (`design kar` + Norman Signifiers).
/// Replaces buried overlapping tilted cards with 4 clearly separated, unmistakably
/// clickable 3D perspective step cards featuring numbered badges, hover-slide
/// 3D elevation, chevron/active signifiers, tactile press scale, and Prev/Next
/// sequential controls.
class Pipeline3DLayerStack extends StatefulWidget {
  const Pipeline3DLayerStack({super.key});

  @override
  State<Pipeline3DLayerStack> createState() => _Pipeline3DLayerStackState();
}

class _Pipeline3DLayerStackState extends State<Pipeline3DLayerStack> {
  int _activeLayer = 0;
  int? _hoveredLayer;
  int? _pressedLayer;

  static const _layers = [
    (
      stepNum: '1',
      shortTab: 'Sticker Scale',
      summaryCue: '20 cm metric pixels-per-cm anchor',
      title: 'Place a flat 20 cm yellow sticker on the flank',
      body:
          'A matte, rigid golden-yellow circle sets exact pixels-per-centimeter on the animal’s mid-side so camera distance never distorts the weight reading.',
      note: 'Optional translucent 1:1 hand circle handles curved flanks.',
      icon: CupertinoIcons.smallcircle_circle,
    ),
    (
      stepNum: '2',
      shortTab: 'Body Silhouette',
      summaryCue: 'YOLOv8s-seg isolates clean contour',
      title: 'Snap one side photo — YOLOv8 isolates the body',
      body:
          'Stand 3–5 meters straight to the side in open shade. KiloMoo segments the clean cattle silhouette and locks onto the yellow disc in under a second.',
      note: 'One clean side shot in shade beats ten rushed angled photos.',
      icon: CupertinoIcons.camera_viewfinder,
    ),
    (
      stepNum: '3',
      shortTab: '9 Connected Landmarks',
      summaryCue: 'YOLOv8s-pose tracks skeletal frame',
      title: 'Connect 9 skeletal points across shoulder, spine & chest',
      body:
          'Nine anatomical landmarks form a connected biometric rig measuring true metric body length, withers height, and thoracic heart-girth depth.',
      note: 'The exact same landmarks power our built-in Schaeffer tape guide.',
      icon: CupertinoIcons.circle_grid_hex,
    ),
    (
      stepNum: '4',
      shortTab: '3D Barrel Volume',
      summaryCue: 'Depth Pro + LASSO outputs live kg',
      title: 'Reconstruct 3D ribcage volume and estimate weight',
      body:
          'Apple Depth Pro lifts the silhouette into a 3D metric surface to measure barrel roundness, outputting live weight in kg, lb, or Maunds — even if your phone locks.',
      note: 'Upload 10+ photos together and confirm stickers in one tap.',
      icon: CupertinoIcons.cube_fill,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final viewportW = MediaQuery.sizeOf(context).width;
    final isDesktop = viewportW >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'How one flat photo becomes a 3D weight reading',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 31 : 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Click any of the four 3D vision stages below to inspect how KiloMoo measures scale, silhouette, landmarks, and barrel volume.',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.secondaryLabel, fontSize: 15.2),
        ),
        const SizedBox(height: 24),

        Container(
          padding: EdgeInsets.all(isDesktop ? 26 : 16),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(20),
            boxShadow: c.cardShadow,
          ),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: _buildClickable3DStack(c)),
                    const SizedBox(width: 28),
                    Expanded(flex: 6, child: _buildActiveDetail(c)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildClickable3DStack(c),
                    const SizedBox(height: 20),
                    _buildActiveDetail(c),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildClickable3DStack(HigColors c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: c.isDark ? const Color(0xFF101521) : const Color(0xFFF3F6FC),
      ),
      child: Column(
        children: [
          for (var idx = 0; idx < _layers.length; idx++) ...[
            _buildInteractive3DStepCard(c, idx),
            if (idx < _layers.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildInteractive3DStepCard(HigColors c, int idx) {
    final layer = _layers[idx];
    final isSelected = _activeLayer == idx;
    final isHovered = _hoveredLayer == idx;
    final isPressed = _pressedLayer == idx;

    // Tactile 3D spatial elevation & perspective tilt toward viewer on hover/active!
    final shiftX = isSelected ? 6.0 : (isHovered ? 4.0 : 0.0);
    final rotY = isSelected ? 0.0 : (isHovered ? -0.02 : -0.045);
    final scale = isPressed ? 0.98 : (isSelected ? 1.012 : 1.0);

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0013)
      ..translateByDouble(shiftX, 0.0, isSelected ? 10.0 : 0.0, 1.0)
      ..rotateY(rotY);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == ui.PointerDeviceKind.mouse) {
          setState(() => _hoveredLayer = idx);
        }
      },
      onExit: (_) => setState(() {
        if (_hoveredLayer == idx) _hoveredLayer = null;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressedLayer = idx),
        onTapUp: (_) => setState(() => _pressedLayer = null),
        onTapCancel: () => setState(() => _pressedLayer = null),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _activeLayer = idx);
        },
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 130),
          curve: HigMotion.easeOut,
          child: TweenAnimationBuilder<Matrix4>(
            tween: Matrix4Tween(begin: matrix, end: matrix),
            duration: const Duration(milliseconds: 160),
            curve: HigMotion.easeOut,
            builder: (context, mat, child) => Transform(
              alignment: Alignment.centerLeft,
              transform: mat,
              child: child,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: HigMotion.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? (c.isDark ? const Color(0xFF1C2538) : Colors.white)
                    : (isHovered
                          ? (c.isDark
                                ? const Color(0xFF171F30)
                                : Colors.white.withValues(alpha: 0.94))
                          : (c.isDark
                                ? const Color(0xFF141A27)
                                : Colors.white.withValues(alpha: 0.76))),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? c.accent
                      : (isHovered
                            ? c.accent.withValues(alpha: 0.45)
                            : c.separator),
                  width: isSelected ? 1.8 : 1.0,
                ),
                boxShadow: isSelected || isHovered
                    ? [
                        BoxShadow(
                          color: c.accent.withValues(
                            alpha: isSelected ? 0.16 : 0.08,
                          ),
                          blurRadius: isSelected ? 18 : 10,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  // Step Number Signifier Badge
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isSelected ? c.accent : c.surfaceWell,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Center(
                      child: Text(
                        layer.stepNum,
                        style: TextStyle(
                          color: isSelected ? Colors.white : c.secondaryLabel,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          layer.shortTab,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.label,
                            fontSize: 14.8,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          layer.summaryCue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 12.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Mini 3D vector diagram
                  SizedBox(
                    width: 44,
                    height: 32,
                    child: CustomPaint(
                      painter: _PlateMiniDiagramPainter(
                        stageIndex: idx,
                        active: isSelected || isHovered,
                        accent: c.accent,
                        muted: c.secondaryLabel,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Explicit HCI Interactive Affordance Signifier (Active dot vs Hover 'View' vs Chevron)
                  if (isSelected)
                    Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: 18,
                      color: c.accent,
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isHovered)
                          Padding(
                            padding: const EdgeInsets.only(right: 3),
                            child: Text(
                              'Inspect',
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 11.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 15,
                          color: isHovered ? c.accent : c.tertiaryLabel,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveDetail(HigColors c) {
    final step = _layers[_activeLayer];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: HigMotion.easeOut,
          switchOutCurve: Curves.easeOut,
          child: Column(
            key: ValueKey(step.shortTab),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.accentSubtle,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(step.icon, size: 20, color: c.accent),
                  ),
                  const Spacer(),
                  // Interactive step dots
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < _layers.length; i++)
                        GestureDetector(
                          onTap: () => setState(() => _activeLayer = i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: i == _activeLayer ? 18 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == _activeLayer
                                    ? c.accent
                                    : c.tertiaryLabel.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                step.title,
                style: TextStyle(
                  color: c.label,
                  fontSize: 22.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.45,
                  height: 1.22,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                step.body,
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 15.2,
                  height: 1.58,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceWell,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.info_circle, size: 16, color: c.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        step.note,
                        style: TextStyle(
                          color: c.label,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Direct Previous / Next Stepper Buttons for effortless sequential exploration
        Row(
          children: [
            AppleGlassCapsule(
              label: 'Previous',
              icon: CupertinoIcons.chevron_left,
              compact: true,
              onTap: _activeLayer > 0
                  ? () => setState(() => _activeLayer--)
                  : null,
            ),
            const SizedBox(width: 8),
            AppleGlassCapsule(
              label: _activeLayer < _layers.length - 1
                  ? 'Next Stage →'
                  : 'Restart Step 1',
              active: true,
              compact: true,
              onTap: () => setState(
                () => _activeLayer = (_activeLayer + 1) % _layers.length,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlateMiniDiagramPainter extends CustomPainter {
  const _PlateMiniDiagramPainter({
    required this.stageIndex,
    required this.active,
    required this.accent,
    required this.muted,
  });

  final int stageIndex;
  final bool active;
  final Color accent;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final col = active ? accent : muted.withValues(alpha: 0.55);
    final stroke = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.5;
    final cy = size.height * 0.5;

    if (stageIndex == 0) {
      canvas.drawCircle(
        Offset(cx, cy),
        9.5,
        Paint()
          ..color = const Color(
            0xFFFACC15,
          ).withValues(alpha: active ? 0.85 : 0.4),
      );
      canvas.drawCircle(Offset(cx, cy), 9.5, stroke);
      canvas.drawCircle(Offset(cx, cy - 9.5), 2.0, Paint()..color = col);
      canvas.drawCircle(Offset(cx, cy + 9.5), 2.0, Paint()..color = col);
    } else if (stageIndex == 1) {
      final p = CattleOutline.pathIn(
        Rect.fromLTWH(3, 3, size.width - 6, size.height - 6),
      );
      canvas.drawPath(p, Paint()..color = col.withValues(alpha: 0.18));
      canvas.drawPath(
        p,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );
    } else if (stageIndex == 2) {
      // Exact 9 canonical YOLOv8s-pose landmarks + 5 predict.py measurement vectors
      final withers = Offset(11, cy - 8);
      final shoulder = Offset(8, cy - 1);
      final fgTop = Offset(17, cy - 8);
      final fgBot = Offset(17, cy + 4);
      final rgTop = Offset(29, cy - 8.5);
      final rgBot = Offset(29, cy + 3);
      final htTop = Offset(33, cy - 8.5);
      final htBot = Offset(33, cy + 10.5);
      final pinBone = Offset(38, cy - 4.5);
      final pts = [
        withers,
        pinBone,
        shoulder,
        fgTop,
        fgBot,
        rgTop,
        rgBot,
        htTop,
        htBot,
      ];
      canvas.drawLine(withers, pinBone, stroke);
      canvas.drawLine(shoulder, pinBone, stroke);
      canvas.drawLine(fgTop, fgBot, stroke);
      canvas.drawLine(rgTop, rgBot, stroke);
      canvas.drawLine(htTop, htBot, stroke);
      for (final p in pts) {
        canvas.drawCircle(p, 1.65, Paint()..color = col);
      }
    } else {
      for (var k = -1; k <= 1; k++) {
        final ox = cx + k * 8.5;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(ox, cy), width: 8.5, height: 19),
          stroke,
        );
      }
      canvas.drawLine(Offset(cx - 13, cy), Offset(cx + 13, cy), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _PlateMiniDiagramPainter oldDelegate) =>
      oldDelegate.stageIndex != stageIndex || oldDelegate.active != active;
}

/// Interactive 3D Curved-Flank Bent-Sticker Foreshortening Simulator.
class CurvedSticker3DDemo extends StatefulWidget {
  const CurvedSticker3DDemo({super.key});

  @override
  State<CurvedSticker3DDemo> createState() => _CurvedSticker3DDemoState();
}

class _CurvedSticker3DDemoState extends State<CurvedSticker3DDemo> {
  double _flankAngleDeg = 34.0;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final rad = _flankAngleDeg * math.pi / 180.0;
    final cosA = math.cos(rad);
    final naiveCm = 20.0 * cosA;
    final weightErrorPct = ((1.0 / math.pow(cosA, 1.8)) - 1.0) * 100.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Interactive 3D bent-sticker geometry check',
            style: TextStyle(
              color: c.label,
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Slide the ribcage tilt to see why aligning a 1:1 circle across two opposite points recovers the true 20.0 cm scale on curved flanks.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 186,
              child: CustomPaint(
                painter: _CurvedFlank3DPainter(angleDeg: _flankAngleDeg),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Flank curve: ${_flankAngleDeg.round()}°',
                style: TextStyle(
                  color: c.label,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                    ),
                  ),
                  child: Slider(
                    value: _flankAngleDeg,
                    min: 0,
                    max: 48,
                    activeColor: c.accent,
                    onChanged: (v) => setState(() => _flankAngleDeg = v),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Foreshortened width',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${naiveCm.toStringAsFixed(1)} cm (+${weightErrorPct.toStringAsFixed(0)}% drift)',
                        style: TextStyle(
                          color: _flankAngleDeg > 12 ? c.amber : c.label,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.accentSubtle,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1:1 two-point circle',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '20.0 cm (0.0% error)',
                        style: TextStyle(
                          color: c.accent,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CurvedFlank3DPainter extends CustomPainter {
  const _CurvedFlank3DPainter({required this.angleDeg});
  final double angleDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C1322), Color(0xFF152238)],
        ).createShader(rect),
    );

    final cx = w * 0.5;
    final cy = h * 0.52;
    final rad = angleDeg * math.pi / 180.0;
    final cosA = math.cos(rad);
    final sinA = math.sin(rad);

    final gridPaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.17)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var r = -3; r <= 3; r++) {
      final yOff = r * 18.0;
      final path = Path();
      for (var s = 0; s <= 24; s++) {
        final u = (s / 24.0) * 2.0 - 1.0;
        final x = cx + u * (w * 0.38) * (0.72 + 0.28 * cosA);
        final bend = (1.0 - u * u) * sinA * 18.0;
        final y = cy + yOff - bend * 0.45;
        if (s == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, gridPaint);
    }
    for (var cIdx = -4; cIdx <= 4; cIdx++) {
      final u = cIdx / 4.0;
      final xTop = cx + u * (w * 0.36) * (0.72 + 0.28 * cosA);
      final xBot = cx + u * (w * 0.40) * (0.72 + 0.28 * cosA);
      canvas.drawLine(
        Offset(xTop, cy - 60),
        Offset(xBot, cy + 60),
        gridPaint,
      );
    }

    const trueR = 46.0;
    final foreshortenedRx = trueR * cosA;

    final stickerRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: foreshortenedRx * 2,
      height: trueR * 2,
    );
    canvas.drawOval(
      stickerRect,
      Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.85),
    );

    canvas.drawCircle(
      Offset(cx, cy),
      trueR,
      Paint()
        ..color = const Color(0xFF60A5FA).withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      trueR,
      Paint()
        ..color = const Color(0xFF93C5FD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final topPt = Offset(cx, cy - trueR);
    final botPt = Offset(cx, cy + trueR);
    canvas.drawLine(
      topPt,
      botPt,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.2,
    );
    for (final pt in [topPt, botPt]) {
      canvas.drawCircle(pt, 5.5, Paint()..color = const Color(0xFF22C55E));
      canvas.drawCircle(
        pt,
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    final tp = TextPainter(
      text: const TextSpan(
        text: 'Green dots: 2 opposite tangent points = true 20.0 cm',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11.2,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 10, tp.width + 16, tp.height + 7),
      const Radius.circular(99),
    );
    canvas.drawRRect(pill, Paint()..color = const Color(0xB30F172A));
    tp.paint(canvas, const Offset(18, 13.5));
  }

  @override
  bool shouldRepaint(covariant _CurvedFlank3DPainter oldDelegate) =>
      oldDelegate.angleDeg != angleDeg;
}

/// 100% Unobscured, Always-Visible 3D Zig-Zag Biometric Scroll-Progress Track!
/// Rendered IN FRONT of page cards inside a dedicated right-margin architectural
/// channel (`>= 1024px`) — or as a sleek top floating wave bar on mobile — so cards
/// NEVER cover or block the 3D zig-zag scroll progress!
class CattleScrollDepthOverlay extends StatelessWidget {
  const CattleScrollDepthOverlay({
    super.key,
    required this.scrollController,
    required this.sectionTitles,
    required this.onJumpToSection,
  });

  final ScrollController scrollController;
  final List<String> sectionTitles;
  final ValueChanged<int> onJumpToSection;

  double _progress() {
    if (!scrollController.hasClients) return 0.0;
    final pos = scrollController.position;
    if (!pos.hasContentDimensions || pos.maxScrollExtent <= 1.0) return 0.0;
    return (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final viewportW = MediaQuery.sizeOf(context).width;
    final showRight3DTrack = viewportW >= 1040;

    if (!showRight3DTrack) {
      // Mobile / tablet progress bar is embedded directly under PublicTopBar
      // via `CattleScrollProgressPill` so it never collides with the navbar!
      return const SizedBox.shrink();
    }

    // Desktop (`>= 1040px`): Dedicated Unobscured Right-Margin 3D Zig-Zag Cattle Ribbon!
    // Quiet at 0% on the plain-text Antigravity opening fold, then glides alive as you scroll!
    return Positioned(
      right: 14,
      top: 96,
      bottom: 88,
      width: 62,
      child: AnimatedBuilder(
        animation: scrollController,
        builder: (context, _) {
          final p = _progress();
          final activeSec = ((p * (sectionTitles.length - 1)).round()).clamp(
            0,
            sectionTitles.length - 1,
          );
          // 100% pure plain Antigravity opening fold at 0% scroll -> glides alive once scrolling!
          final showRail = p >= 0.015;
          final railOpacity = showRail ? 1.0 : 0.0;

          return IgnorePointer(
            ignoring: !showRail,
            child: AnimatedOpacity(
              opacity: railOpacity,
              duration: const Duration(milliseconds: 220),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: c.isDark
                          ? const Color(0xB8141A26)
                          : Colors.white.withValues(alpha: 0.76),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: c.isDark
                            ? Colors.white.withValues(alpha: 0.16)
                            : Colors.white.withValues(alpha: 0.94),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(
                            alpha: 0.07,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Top Bull Contour Icon + % Readout
                        Tooltip(
                          message:
                              'Viewed ${(p * 100).round()}% · Click track to jump',
                          child: Column(
                            children: [
                              SizedBox(
                                width: 32,
                                height: 22,
                                child: CustomPaint(
                                  painter: _BullContourProgressPainter(
                                    progress: p,
                                    accent: c.accent,
                                    track: c.tertiaryLabel.withValues(
                                      alpha: 0.34,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${(p * 100).round()}%',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    ui.FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Main Vertical 3D Zig-Zag Biometric Measuring-Tape Track (Clickable!)
                        Expanded(
                          child: LayoutBuilder(
                            builder: (ctx, cns) {
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: (d) {
                                  final frac = (d.localPosition.dy /
                                          math.max(1.0, cns.maxHeight))
                                      .clamp(0.0, 1.0);
                                  final targetIdx =
                                      (frac * (sectionTitles.length - 1))
                                          .round();
                                  HapticFeedback.selectionClick();
                                  onJumpToSection(targetIdx);
                                },
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: CustomPaint(
                                    size: Size(62, cns.maxHeight),
                                    painter: _Vertical3DZigZagTrackPainter(
                                      progress: p,
                                      sectionCount: sectionTitles.length,
                                      activeSection: activeSec,
                                      colors: c,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Vertical3DZigZagTrackPainter extends CustomPainter {
  const _Vertical3DZigZagTrackPainter({
    required this.progress,
    required this.sectionCount,
    required this.activeSection,
    required this.colors,
  });

  final double progress;
  final int sectionCount;
  final int activeSection;
  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 16) return;

    const padY = 10.0;
    final usableH = h - padY * 2;
    const samples = 84;
    final pts = List<Offset>.filled(samples + 1, Offset.zero);
    final zVals = Float64List(samples + 1);

    // 3.5 full 3D S-wave zig-zag oscillations down the dedicated track!
    const waves = 3.5 * math.pi * 2;
    final ampX = w * 0.25;

    for (var i = 0; i <= samples; i++) {
      final u = i / samples;
      final y = padY + u * usableH;
      final theta = u * waves;
      final x = w * 0.5 + math.sin(theta) * ampX;
      final z = math.cos(theta); // -1..+1 3D depth foreshortening
      pts[i] = Offset(x, y);
      zVals[i] = z;
    }

    final activeIdx = (progress.clamp(0.0, 1.0) * samples).round().clamp(
      0,
      samples,
    );

    // 1. Unvisited 3D Zig-Zag Track Ahead
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = activeIdx; i < samples; i++) {
      final depthT = ((zVals[i] + 1.0) * 0.5).clamp(0.0, 1.0);
      trackPaint
        ..strokeWidth = 1.8 + 2.0 * depthT
        ..color = colors.tertiaryLabel.withValues(
          alpha: (colors.isDark ? 0.28 : 0.22) * (0.55 + 0.45 * depthT),
        );
      canvas.drawLine(pts[i], pts[i + 1], trackPaint);
    }

    // 2. Active Illuminated 3D Zig-Zag Measuring-Tape Ribbon + Scale Ticks
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final tickPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (var i = 0; i < activeIdx; i++) {
      final depthT = ((zVals[i] + 1.0) * 0.5).clamp(0.0, 1.0);
      final ribbonW = 2.6 + 3.4 * depthT;
      final col = Color.lerp(
        colors.accent,
        const Color(0xFF0EA5E9),
        i / math.max(1, samples),
      )!;

      glowPaint
        ..strokeWidth = ribbonW * 2.1
        ..color = col.withValues(alpha: 0.18 * (0.5 + 0.5 * depthT));
      canvas.drawLine(pts[i], pts[i + 1], glowPaint);

      corePaint
        ..strokeWidth = ribbonW
        ..color = col.withValues(alpha: 0.72 + 0.28 * depthT);
      canvas.drawLine(pts[i], pts[i + 1], corePaint);

      if (i % 3 == 0 && i > 0) {
        final tan = pts[i + 1] - pts[i - 1];
        final len = tan.distance;
        if (len > 0.2) {
          final nx = -tan.dy / len;
          final ny = tan.dx / len;
          final halfT = ribbonW * 0.85;
          tickPaint.color = Colors.white.withValues(alpha: 0.65 * depthT);
          canvas.drawLine(
            Offset(pts[i].dx - nx * halfT, pts[i].dy - ny * halfT),
            Offset(pts[i].dx + nx * halfT, pts[i].dy + ny * halfT),
            tickPaint,
          );
        }
      }
    }

    // 3. Section Milestone Nodes along the 3D Zig-Zag Curve
    for (var s = 0; s < sectionCount; s++) {
      final u = sectionCount <= 1 ? 0.0 : s / (sectionCount - 1);
      final idx = (u * samples).round().clamp(0, samples);
      final pt = pts[idx];
      final reached = idx <= activeIdx;
      final isCurrent = s == activeSection;
      canvas.drawCircle(
        pt,
        isCurrent ? 4.4 : 2.8,
        Paint()
          ..color = reached
              ? colors.accent
              : colors.tertiaryLabel.withValues(alpha: 0.4),
      );
      if (isCurrent) {
        canvas.drawCircle(
          pt,
          4.4,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }

    // 4. Leading 3D Golden Calibration Marker Bead
    final headPt = pts[activeIdx];
    canvas.drawCircle(
      headPt,
      10.0,
      Paint()..color = colors.accent.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      headPt,
      5.4,
      Paint()..color = const Color(0xFFFACC15),
    );
    canvas.drawCircle(
      headPt,
      5.4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _Vertical3DZigZagTrackPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeSection != activeSection ||
      oldDelegate.colors.isDark != colors.isDark;
}

class _HorizontalZigZagTapePainter extends CustomPainter {
  _HorizontalZigZagTapePainter({
    required this.colors,
    required this.scrollController,
  }) : super(repaint: scrollController);

  final HigColors colors;
  final ScrollController scrollController;

  double _currentProgress() {
    if (!scrollController.hasClients) return 0.0;
    final pos = scrollController.position;
    if (!pos.hasContentDimensions || pos.maxScrollExtent <= 1.0) return 0.0;
    return (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 4) return;
    final curP = _currentProgress();
    const samples = 44;
    final pts = List<Offset>.generate(samples + 1, (i) {
      final u = i / samples;
      return Offset(u * w, h * 0.5 + math.sin(u * math.pi * 8) * (h * 0.30));
    });
    final activeIdx = (curP.clamp(0.0, 1.0) * samples).round();

    final trackPaint = Paint()
      ..color = colors.tertiaryLabel.withValues(alpha: 0.28)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = activeIdx; i < samples; i++) {
      canvas.drawLine(pts[i], pts[i + 1], trackPaint);
    }

    final activePaint = Paint()
      ..color = colors.accent
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < activeIdx; i++) {
      canvas.drawLine(pts[i], pts[i + 1], activePaint);
    }

    canvas.drawCircle(
      pts[activeIdx],
      3.8,
      Paint()..color = const Color(0xFFFACC15),
    );
  }

  @override
  bool shouldRepaint(covariant _HorizontalZigZagTapePainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark ||
      oldDelegate.scrollController != scrollController;
}

/// Zero-rebuild, RepaintBoundary-isolated mobile scroll progress bar.
/// Drives its custom painters directly from `scrollController` (`super(repaint:)`)
/// without rebuilding widgets or running `BackdropFilter` on every scroll pixel!
class CattleScrollProgressPill extends StatefulWidget {
  const CattleScrollProgressPill({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  State<CattleScrollProgressPill> createState() =>
      _CattleScrollProgressPillState();
}

class _CattleScrollProgressPillState extends State<CattleScrollProgressPill> {
  final ValueNotifier<int> _pctNotifier = ValueNotifier<int>(0);
  final ValueNotifier<bool> _visibleNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant CattleScrollProgressPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_onScroll);
      widget.scrollController.addListener(_onScroll);
      _onScroll();
    }
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _pctNotifier.dispose();
    _visibleNotifier.dispose();
    super.dispose();
  }

  void _onScroll() {
    final sc = widget.scrollController;
    if (!sc.hasClients) return;
    final pos = sc.position;
    if (!pos.hasContentDimensions || pos.maxScrollExtent <= 1.0) return;
    final p = (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
    final vis = p > 0.015;
    if (_visibleNotifier.value != vis) {
      _visibleNotifier.value = vis;
    }
    final pct = (p * 100).round();
    if (_pctNotifier.value != pct) {
      _pctNotifier.value = pct;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final skipBlur = shouldSkipRealtimeBackdropBlur(context);

    final barInner = Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: c.isDark
            ? const Color(0xEB141923)
            : Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: c.isDark
              ? Colors.white.withValues(alpha: 0.16)
              : c.separator,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 19,
            child: CustomPaint(
              painter: _BullContourProgressPainter(
                accent: c.accent,
                track: c.tertiaryLabel.withValues(alpha: 0.30),
                scrollController: widget.scrollController,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: SizedBox(
              height: 14,
              child: CustomPaint(
                painter: _HorizontalZigZagTapePainter(
                  colors: c,
                  scrollController: widget.scrollController,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          ValueListenableBuilder<int>(
            valueListenable: _pctNotifier,
            builder: (context, pct, _) => Text(
              '$pct%',
              style: TextStyle(
                color: c.label,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    return IgnorePointer(
      child: RepaintBoundary(
        child: ValueListenableBuilder<bool>(
          valueListenable: _visibleNotifier,
          child: skipBlur
              ? barInner
              : ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: barInner,
                  ),
                ),
          builder: (context, visible, child) => AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BullContourProgressPainter extends CustomPainter {
  _BullContourProgressPainter({
    this.progress = 0.0,
    required this.accent,
    required this.track,
    this.scrollController,
  }) : super(repaint: scrollController);

  final double progress;
  final Color accent;
  final Color track;
  final ScrollController? scrollController;

  double _currentProgress() {
    final sc = scrollController;
    if (sc == null) return progress;
    if (!sc.hasClients) return 0.0;
    final pos = sc.position;
    if (!pos.hasContentDimensions || pos.maxScrollExtent <= 1.0) return 0.0;
    return (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final curP = _currentProgress();
    final bullPath = CattleOutline.pathIn(Offset.zero & size);

    // Base real-photo cow silhouette (soft tonal fill + crisp hairline)
    canvas.drawPath(
      bullPath,
      Paint()
        ..color = track.withValues(alpha: 0.55)
        ..style = PaintingStyle.fill,
    );

    // Left-to-right progress fill inside the real cow silhouette
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, size.width * curP.clamp(0.08, 1.0), size.height),
    );
    canvas.drawPath(
      bullPath,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill,
    );
    canvas.restore();

    canvas.drawPath(
      bullPath,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BullContourProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.scrollController != scrollController;
}
