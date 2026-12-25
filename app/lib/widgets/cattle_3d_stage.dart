import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/apple_hig.dart';
import 'cow_scan_slider.dart';
import 'hero_bull_3d_data.dart';

class _StageRepaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Flagship Interactive 3D Photogrammetric Cattle Vision Stage.
/// Renders the real 1,691-point 3D Depth Pro cattle point cloud, 3D 20 cm
/// reference sticker plane, 3D ribcage Heart-Girth loop, and 9 YOLOv8-pose
/// landmarks — with drag-to-orbit inertia AND 1-tap switch to `CowScanSlider`.
class Cattle3DHeroStage extends StatefulWidget {
  const Cattle3DHeroStage({super.key});

  @override
  State<Cattle3DHeroStage> createState() => _Cattle3DHeroStageState();
}

class _Cattle3DHeroStageState extends State<Cattle3DHeroStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final _StageRepaint _repaint;

  int _mode = 0; // 0 = 3D Depth Cloud, 1 = Photo vs AI Split
  bool _showGirthAndLength = true;
  bool _showSticker = true;
  bool _showLandmarks = true;

  double _yaw = 0.36; // ~20.6 deg three-quarter sculptural angle on first frame!
  double _pitch = 0.11; // ~6.3 deg slight overhead elevation
  double _velYaw = 0.0;
  double _velPitch = 0.0;

  bool _dragging = false;
  double _lastInteractionTime = -10.0;
  double _time = 0.0;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _repaint = _StageRepaint();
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
    if (_mode != 0) return;

    if (!_dragging) {
      if (_velYaw.abs() > 0.001 || _velPitch.abs() > 0.001) {
        _yaw = (_yaw + _velYaw * dt).clamp(-1.05, 1.05);
        _pitch = (_pitch + _velPitch * dt).clamp(-0.36, 0.44);
        final decay = math.pow(0.04, dt).toDouble();
        _velYaw *= decay;
        _velPitch *= decay;
      } else if (_time - _lastInteractionTime > 2.4) {
        // Smooth sculptural auto-orbit wave between -24 deg and +28 deg
        final targetYaw = 0.06 + 0.42 * math.sin(_time * 0.52);
        final targetPitch = 0.11 + 0.055 * math.cos(_time * 0.39);
        final blend = (dt * 2.2).clamp(0.0, 1.0);
        _yaw += (targetYaw - _yaw) * blend;
        _pitch += (targetPitch - _pitch) * blend;
      }
    }
    _repaint.ping();
  }

  void _resetOrbit() {
    _velYaw = 0;
    _velPitch = 0;
    _yaw = 0.36;
    _pitch = 0.11;
    _lastInteractionTime = -10.0;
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
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;

    return Container(
      padding: EdgeInsets.all(isDesktop ? 14 : 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(isDesktop ? 24 : 18),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Studio Mode & Layer Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                // Primary Mode Switcher: 3D Depth Cloud vs Photo vs AI Split
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: c.surfaceWell,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ModeTabButton(
                        icon: CupertinoIcons.cube_box_fill,
                        label: '3D Depth Cloud',
                        active: _mode == 0,
                        onTap: () => setState(() => _mode = 0),
                      ),
                      _ModeTabButton(
                        icon: CupertinoIcons.slider_horizontal_3,
                        label: 'Photo vs AI Split',
                        active: _mode == 1,
                        onTap: () => setState(() => _mode = 1),
                      ),
                    ],
                  ),
                ),

                // Layer Filter Chips (in 3D mode — single clean row on mobile & desktop)
                if (_mode == 0)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LayerToggleChip(
                          label: isDesktop ? '3D Girth & Length' : 'Girth & Length',
                          dotColor: const Color(0xFFF59E0B),
                          active: _showGirthAndLength,
                          onTap: () {
                            setState(
                              () => _showGirthAndLength = !_showGirthAndLength,
                            );
                            _repaint.ping();
                          },
                        ),
                        const SizedBox(width: 6),
                        _LayerToggleChip(
                          label: isDesktop ? '20 cm Sticker' : 'Sticker',
                          dotColor: const Color(0xFF22C55E),
                          active: _showSticker,
                          onTap: () {
                            setState(() => _showSticker = !_showSticker);
                            _repaint.ping();
                          },
                        ),
                        const SizedBox(width: 6),
                        _LayerToggleChip(
                          label: isDesktop ? '9 Landmarks' : '9 Points',
                          dotColor: const Color(0xFF60A5FA),
                          active: _showLandmarks,
                          onTap: () {
                            setState(() => _showLandmarks = !_showLandmarks);
                            _repaint.ping();
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Main Viewport (IndexedStack keeps CowScanSlider mounted & instant!)
          IndexedStack(
            index: _mode,
            children: [
              _build3DCloudViewport(c, isDesktop: isDesktop),
              const CowScanSlider(),
            ],
          ),

          const SizedBox(height: 12),

          // Bottom Caption & Proof Metrics
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                Text(
                  _mode == 0
                      ? 'Drag anywhere on the 3D bull to rotate real Depth Pro geometry & biometric planes.'
                      : 'Drag the handle across the bull to compare original photo and automatic body + sticker lock.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _metricSpan(c, '1,691', '3D pts'),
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

  Widget _build3DCloudViewport(HigColors c, {required bool isDesktop}) {
    final compactHud = MediaQuery.sizeOf(context).width < 560;
    // Match CowScanSlider's exact 4:3 aspect ratio so IndexedStack has 0px height delta!
    return AspectRatio(
      aspectRatio: 4.0 / 3.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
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
            },
            onPanUpdate: (d) {
              _yaw = (_yaw + d.delta.dx * 0.0075).clamp(-1.05, 1.05);
              _pitch = (_pitch + d.delta.dy * 0.0055).clamp(-0.36, 0.44);
              _lastInteractionTime = _time;
              _repaint.ping();
            },
            onPanEnd: (d) {
              _dragging = false;
              _velYaw = (d.velocity.pixelsPerSecond.dx * 0.0018).clamp(
                -2.6,
                2.6,
              );
              _velPitch = (d.velocity.pixelsPerSecond.dy * 0.0012).clamp(
                -1.6,
                1.6,
              );
              _lastInteractionTime = _time;
            },
            onPanCancel: () {
              _dragging = false;
              _lastInteractionTime = _time;
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _Bull3DCloudPainter(
                      yawProvider: () => _yaw,
                      pitchProvider: () => _pitch,
                      timeProvider: () => _time,
                      showGirthAndLength: _showGirthAndLength,
                      showSticker: _showSticker,
                      showLandmarks: _showLandmarks,
                      repaint: _repaint,
                    ),
                  ),
                ),

                // Top-left Live Optical HUD Badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0F172A),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF22C55E),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            compactHud
                                ? 'Drag to Orbit 3D'
                                : 'Real Depth Pro 3D Cloud  ·  Drag to Orbit',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Top-right Reset Angle chip
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: _resetOrbit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0F172A),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.arrow_counterclockwise,
                            size: 12,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Reset 3D',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
            fontFeatures: const [FontFeature.tabularFigures()],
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
}

class _Bull3DCloudPainter extends CustomPainter {
  _Bull3DCloudPainter({
    required this.yawProvider,
    required this.pitchProvider,
    required this.timeProvider,
    required this.showGirthAndLength,
    required this.showSticker,
    required this.showLandmarks,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final double Function() yawProvider;
  final double Function() pitchProvider;
  final double Function() timeProvider;
  final bool showGirthAndLength;
  final bool showSticker;
  final bool showLandmarks;

  static final int _pointCount = HeroBull3DData.packedPoints.length ~/ 5;
  static final Int32List _order = Int32List(_pointCount);
  static final Float64List _projX = Float64List(_pointCount);
  static final Float64List _projY = Float64List(_pointCount);
  static final Float64List _projZ = Float64List(_pointCount);
  static final Float64List _origZ = Float64List(_pointCount);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // 1. Deep Studio Optical Slate Backdrop
    final bgRect = Offset.zero & size;
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C121E), Color(0xFF131D2E), Color(0xFF0E1624)],
        ).createShader(bgRect),
    );

    // Subtle radial optical glow behind the bull
    final isCompact = w < 520;
    final center = Offset(w * 0.50, h * (isCompact ? 0.56 : 0.54));
    final glowRad = math.min(w, h) * 0.62;
    canvas.drawCircle(
      center,
      glowRad,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF2563EB).withValues(alpha: 0.20),
            const Color(0xFF0EA5E9).withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: glowRad)),
    );

    final yaw = yawProvider();
    final pitch = pitchProvider();
    final t = timeProvider();
    final cy = math.cos(yaw);
    final sy = math.sin(yaw);
    final cp = math.cos(pitch);
    final sp = math.sin(pitch);

    final modelScale = math.min(w * 0.39, h * 0.52);
    const camDist = 2.65;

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

    // 2. 3D Perspective Calibration Floor Grid under hooves (y = 0.74)
    const floorY = 0.75;
    final gridPaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.12)
      ..strokeWidth = 1.0;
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

    // 3. Draw rear half of 3D Heart-Girth Ribbon BEFORE point cloud (true 3D occlusion!)
    final kps = HeroBull3DData.keypoints;
    final fgTop = kps['front_girth_top'];
    final fgBot = kps['front_girth_bottom'];
    if (showGirthAndLength && fgTop != null && fgBot != null) {
      _drawGirthHalf(
        canvas: canvas,
        fgTop: fgTop,
        fgBot: fgBot,
        project3D: project3D,
        projectDepth: projectDepth,
        frontHalf: false,
      );
    }

    // 4. Project & depth-sort all 1,691 real Depth Pro 3D points
    const packed = HeroBull3DData.packedPoints;
    for (var i = 0; i < _pointCount; i++) {
      final base = i * 5;
      final x = packed[base] * 0.001;
      final y = packed[base + 1] * 0.001;
      final z = packed[base + 2] * 0.001;
      final rx = x * cy + z * sy;
      final rz = -x * sy + z * cy;
      final ry = y * cp - rz * sp;
      final rz2 = y * sp + rz * cp;
      final persp = camDist / (camDist - rz2).clamp(0.6, 10.0);
      _projX[i] = center.dx + rx * modelScale * persp;
      _projY[i] = center.dy + ry * modelScale * persp;
      _projZ[i] = rz2;
      _origZ[i] = z;
      _order[i] = i;
    }

    // Fast insertion/timsort via Dart list wrapper on indices
    final sortedIndices = List<int>.generate(_pointCount, (i) => i)
      ..sort((a, b) => _projZ[a].compareTo(_projZ[b]));

    // Subtle travelling optical depth scan wave across X
    final scanX = -1.25 + ((t * 0.48) % 2.50);
    final ptPaint = Paint()..style = PaintingStyle.fill;

    for (var k = 0; k < _pointCount; k++) {
      final idx = sortedIndices[k];
      final base = idx * 5;
      final rgb = packed[base + 3];
      final isBack = packed[base + 4] == 1;
      final x = packed[base] * 0.001;
      final oz = _origZ[idx];

      final depthT = ((oz + 0.06) / 0.30).clamp(0.0, 1.0);
      final cr = (rgb >> 16) & 255;
      final cg = (rgb >> 8) & 255;
      final cb = rgb & 255;

      // Blend natural bull coat shading with Depth Pro optical blue/cyan relief
      var rCol = (cr * 0.42 + (38 + depthT * 68) * 0.58).round();
      var gCol = (cg * 0.42 + (105 + depthT * 125) * 0.58).round();
      var bCol = (cb * 0.42 + (235 + depthT * 20) * 0.58).round();

      // Subtle scan-beam highlight
      final dScan = (x - scanX).abs();
      if (dScan < 0.14 && !isBack) {
        final boost = (1.0 - dScan / 0.14) * 0.42;
        rCol = (rCol + (180 - rCol) * boost).round();
        gCol = (gCol + (235 - gCol) * boost).round();
        bCol = (bCol + (255 - bCol) * boost).round();
      }

      if (isBack) {
        ptPaint.color = Color.fromARGB(115, rCol ~/ 2, gCol ~/ 2, (bCol * 3) ~/ 5);
        canvas.drawCircle(
          Offset(_projX[idx], _projY[idx]),
          w < 520 ? 1.4 : 1.75,
          ptPaint,
        );
      } else {
        ptPaint.color = Color.fromARGB(
          238,
          rCol.clamp(0, 255),
          gCol.clamp(0, 255),
          bCol.clamp(0, 255),
        );
        final rad = (w < 520 ? 1.95 : 2.55) + depthT * 0.55;
        canvas.drawCircle(Offset(_projX[idx], _projY[idx]), rad, ptPaint);
      }
    }

    // 5. Front half of 3D Heart-Girth Ribbon + Body-Length 3D Vector
    if (showGirthAndLength && fgTop != null && fgBot != null) {
      _drawGirthHalf(
        canvas: canvas,
        fgTop: fgTop,
        fgBot: fgBot,
        project3D: project3D,
        projectDepth: projectDepth,
        frontHalf: true,
      );
    }

    final sh = kps['shoulder_bone'];
    final pn = kps['pin_bone'];
    Offset? bodyLenLabelPos;
    if (showGirthAndLength && sh != null && pn != null) {
      final pSh = project3D(sh[0], sh[1], sh[2] + 0.02);
      final pPn = project3D(pn[0], pn[1], pn[2] + 0.02);
      canvas.drawLine(
        pSh,
        pPn,
        Paint()
          ..color = Colors.black54
          ..strokeWidth = 4.8
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        pSh,
        pPn,
        Paint()
          ..color = const Color(0xFF60A5FA)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      bodyLenLabelPos = Offset.lerp(pSh, pPn, 0.25)! + const Offset(-6, 24);
    }

    // 6. 3D 20 cm Yellow Reference Sticker Plane & Normal Axis
    Offset? stickerLabelPos;
    if (showSticker) {
      const sc = HeroBull3DData.stickerCenter;
      const sr = HeroBull3DData.stickerRadius;
      final discPath = Path();
      const segs = 28;
      for (var s = 0; s <= segs; s++) {
        final ang = (s / segs) * math.pi * 2;
        final px = sc[0] + math.cos(ang) * sr;
        final py = sc[1] + math.sin(ang) * sr;
        final pt = project3D(px, py, sc[2] + 0.016);
        if (s == 0) {
          discPath.moveTo(pt.dx, pt.dy);
        } else {
          discPath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        discPath,
        Paint()
          ..color = const Color(0xFFEAB308).withValues(alpha: 0.78)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        discPath,
        Paint()
          ..color = const Color(0xFF22C55E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      final pCenter = project3D(sc[0], sc[1], sc[2] + 0.018);
      final pNormal = project3D(sc[0], sc[1], sc[2] + 0.13);
      canvas.drawLine(
        pCenter,
        pNormal,
        Paint()
          ..color = const Color(0xFF22C55E)
          ..strokeWidth = 1.8,
      );
      canvas.drawCircle(
        pNormal,
        3.0,
        Paint()..color = const Color(0xFF22C55E),
      );
      stickerLabelPos = pCenter + const Offset(8, -28);
    }

    // 7. 9 YOLOv8-Pose 3D Landmarks
    if (showLandmarks) {
      for (final entry in kps.entries) {
        final v = entry.value;
        final pt = project3D(v[0], v[1], v[2] + 0.022);
        canvas.drawCircle(pt, 5.2, Paint()..color = Colors.black54);
        canvas.drawCircle(pt, 3.8, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawCircle(
          pt,
          3.8,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }

    // 8. Draw all floating labels LAST and clamped clear of top HUD bar!
    Offset clampHud(Offset p) => Offset(
      p.dx.clamp(54.0, w - 54.0),
      p.dy.clamp(56.0, h - 22.0),
    );
    if (bodyLenLabelPos != null) {
      _drawFloatingTag(
        canvas,
        'Body Length',
        clampHud(bodyLenLabelPos),
        const Color(0xE61D4ED8),
      );
    }
    if (stickerLabelPos != null) {
      _drawFloatingTag(
        canvas,
        '20 cm Sticker',
        clampHud(stickerLabelPos),
        const Color(0xE615803D),
      );
    }
    if (showGirthAndLength && fgTop != null) {
      final pTop = project3D(fgTop[0], fgTop[1], fgTop[2] + 0.02);
      _drawFloatingTag(
        canvas,
        '3D Heart Girth',
        clampHud(pTop + const Offset(0, -20)),
        const Color(0xE6D97706),
      );
    }
  }

  void _drawGirthHalf({
    required Canvas canvas,
    required List<double> fgTop,
    required List<double> fgBot,
    required Offset Function(double, double, double) project3D,
    required double Function(double, double, double) projectDepth,
    required bool frontHalf,
  }) {
    final gx = (fgTop[0] + fgBot[0]) * 0.5;
    final gyMid = (fgTop[1] + fgBot[1]) * 0.5;
    final ry = (fgBot[1] - fgTop[1]).abs() * 0.52;
    const rzRadius = 0.21; // True 3D barrel half-width in Z!

    const steps = 40;
    Offset? prevPt;
    double? prevDepth;

    final solidPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    final shadowPaint = Paint()
      ..color = Colors.black54
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    final backPaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.42)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final centerDepth = projectDepth(gx, gyMid, 0.0);

    for (var i = 0; i <= steps; i++) {
      final theta = (i / steps) * math.pi * 2;
      final py = gyMid - math.cos(theta) * ry;
      final pz = math.sin(theta) * rzRadius;
      final d = projectDepth(gx, py, pz);
      final pt = project3D(gx, py, pz);
      final isFront = d >= centerDepth;

      if (prevPt != null && prevDepth != null) {
        if (frontHalf && isFront) {
          canvas.drawLine(prevPt, pt, shadowPaint);
          canvas.drawLine(prevPt, pt, solidPaint);
        } else if (!frontHalf && !isFront && i.isEven) {
          canvas.drawLine(prevPt, pt, backPaint);
        }
      }
      prevPt = pt;
      prevDepth = d;
    }
  }

  void _drawFloatingTag(Canvas canvas, String text, Offset pos, Color bg) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.2,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: pos,
        width: tp.width + 14,
        height: tp.height + 7,
      ),
      const Radius.circular(99),
    );
    canvas.drawRRect(rect, Paint()..color = bg);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _Bull3DCloudPainter oldDelegate) =>
      oldDelegate.showGirthAndLength != showGirthAndLength ||
      oldDelegate.showSticker != showSticker ||
      oldDelegate.showLandmarks != showLandmarks;
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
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
    final c = HigColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: HigMotion.quick,
          curve: HigMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: active ? c.cardSolid : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            boxShadow: active ? c.cardShadow : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? c.accent : c.secondaryLabel,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? c.label : c.secondaryLabel,
                  fontSize: 12.8,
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

class _LayerToggleChip extends StatelessWidget {
  const _LayerToggleChip({
    required this.label,
    required this.dotColor,
    required this.active,
    required this.onTap,
  });

  final String label;
  final Color dotColor;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: HigMotion.quick,
          curve: HigMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? dotColor.withValues(alpha: c.isDark ? 0.18 : 0.11)
                : c.surfaceWell,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: active
                  ? dotColor.withValues(alpha: 0.45)
                  : c.separator,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(
                  color: active ? dotColor : c.tertiaryLabel,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? c.label : c.secondaryLabel,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive 3D Isometric Exploded Vision Pipeline Stack.
/// Shows the 4 spatial vision planes stacked in true 3D perspective:
/// 1. 20 cm Sticker Scale -> 2. YOLOv8-seg Mask -> 3. 9 Pose Landmarks -> 4. Depth Pro 3D Cloud.
class Pipeline3DLayerStack extends StatefulWidget {
  const Pipeline3DLayerStack({super.key});

  @override
  State<Pipeline3DLayerStack> createState() => _Pipeline3DLayerStackState();
}

class _Pipeline3DLayerStackState extends State<Pipeline3DLayerStack> {
  int _activeLayer = 0;
  Offset _hoverTilt = Offset.zero;

  static const _layers = [
    (
      shortTab: '1. Sticker',
      mobileTab: '1. Sticker',
      badge: 'Plane 1 · Scale Anchor',
      title: 'Place a flat 20 cm yellow sticker on the flank',
      body:
          'A matte, rigid golden-yellow circle sets exact pixels-per-centimeter on the animal’s mid-side so camera distance never distorts the weight reading.',
      tip: 'Tip: Optional translucent 1:1 hand circle handles curved flanks.',
      tint: Color(0xFFEAB308),
      icon: CupertinoIcons.smallcircle_circle,
    ),
    (
      shortTab: '2. Photo & Mask',
      mobileTab: '2. Mask',
      badge: 'Plane 2 · Silhouette Lock',
      title: 'Snap one side photo — YOLOv8 isolates the body',
      body:
          'Stand 3–5 meters straight to the side in open shade. KiloMoo segments the clean cattle contour and locks onto the yellow disc in under a second.',
      tip: 'Tip: One clean side shot in shade beats ten angled photos.',
      tint: Color(0xFF22C55E),
      icon: CupertinoIcons.camera_viewfinder,
    ),
    (
      shortTab: '3. Landmarks',
      mobileTab: '3. Points',
      badge: 'Plane 3 · 9 Skeletal Points',
      title: 'Track shoulder, pin bone, withers & chest girth',
      body:
          'Nine anatomical keypoints measure true metric body length, height, and thoracic depth — the exact same points used in Schaeffer tape weighing.',
      tip: 'Tip: Built-in tape calculator is included for physical checkups.',
      tint: Color(0xFF3B82F6),
      icon: CupertinoIcons.scope,
    ),
    (
      shortTab: '4. 3D Weight',
      mobileTab: '4. 3D Weight',
      badge: 'Plane 4 · Depth Pro Volume',
      title: 'Reconstruct 3D ribcage volume & estimate weight',
      body:
          'Apple Depth Pro lifts the silhouette into a 3D metric point cloud to capture barrel roundness, outputting live weight in kg, lb, or Maunds — even while your phone is locked.',
      tip: 'Tip: Upload 10+ photos at once and confirm stickers in one tap.',
      tint: Color(0xFF6366F1),
      icon: CupertinoIcons.cube_box_fill,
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
          'Tap any 3D vision plane to inspect how KiloMoo measures scale, body outline, landmarks, and barrel volume.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.secondaryLabel,
            fontSize: 15.2,
          ),
        ),
        const SizedBox(height: 18),

        // Compact horizontal step pills (keeps mobile 1-tap switching effortless)
        Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: c.surfaceWell,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _layers.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _activeLayer = i),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: AnimatedContainer(
                          duration: HigMotion.quick,
                          curve: HigMotion.easeOut,
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 15 : 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _activeLayer == i
                                ? c.cardSolid
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: _activeLayer == i ? c.cardShadow : null,
                          ),
                          child: Text(
                            isDesktop
                                ? _layers[i].shortTab
                                : _layers[i].mobileTab,
                            style: TextStyle(
                              color: _activeLayer == i
                                  ? c.label
                                  : c.secondaryLabel,
                              fontSize: isDesktop ? 13.5 : 12.6,
                              fontWeight: _activeLayer == i
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),

        Container(
          padding: EdgeInsets.all(isDesktop ? 28 : 18),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(22),
            boxShadow: c.cardShadow,
          ),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: _buildIsometricStack(c)),
                    const SizedBox(width: 30),
                    Expanded(flex: 6, child: _buildActiveDetail(c)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildIsometricStack(c),
                    const SizedBox(height: 20),
                    _buildActiveDetail(c),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildIsometricStack(HigColors c) {
    return MouseRegion(
      onHover: (e) {
        if (e.kind != PointerDeviceKind.mouse) return;
        final box = context.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          final nx = ((e.localPosition.dx / box.size.width) * 2 - 1).clamp(
            -1.0,
            1.0,
          );
          final ny = ((e.localPosition.dy / box.size.height) * 2 - 1).clamp(
            -1.0,
            1.0,
          );
          setState(() => _hoverTilt = Offset(nx, ny));
        }
      },
      onExit: (_) => setState(() => _hoverTilt = Offset.zero),
      child: Container(
        height: 326,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: c.isDark ? const Color(0xFF13161C) : const Color(0xFFF1F5FB),
          borderRadius: BorderRadius.circular(18),
        ),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween<Offset>(begin: Offset.zero, end: _hoverTilt),
          duration: const Duration(milliseconds: 180),
          curve: HigMotion.easeOut,
          builder: (context, tilt, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // 4 Isometric 3D Planes rendered back-to-front (3 down to 0)
                for (var idx = _layers.length - 1; idx >= 0; idx--)
                  _buildSingle3DPlane(c, idx, tilt),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSingle3DPlane(HigColors c, int idx, Offset tilt) {
    final isSelected = idx == _activeLayer;
    final layer = _layers[idx];

    // Vertical isometric offset + pop-out lift when selected!
    final baseY = (idx - 1.5) * 44.0;
    final popY = isSelected ? -8.0 : 0.0;
    final popScale = isSelected ? 1.03 : 0.95;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateX(0.52 - tilt.dy * 0.07)
      ..rotateZ(-0.26 + tilt.dx * 0.06);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 220),
      curve: HigMotion.easeOut,
      top: 112 + baseY + popY,
      child: GestureDetector(
        onTap: () => setState(() => _activeLayer = idx),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedScale(
            scale: popScale,
            duration: const Duration(milliseconds: 220),
            curve: HigMotion.easeOut,
            child: Transform(
              alignment: Alignment.center,
              transform: matrix,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: HigMotion.easeOut,
                width: 268,
                height: 112,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (c.isDark
                            ? const Color(0xFF1F2737)
                            : Colors.white)
                      : (c.isDark
                            ? const Color(0xCC181C24)
                            : Colors.white.withValues(alpha: 0.78)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? layer.tint
                        : layer.tint.withValues(alpha: 0.32),
                    width: isSelected ? 2.0 : 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? layer.tint.withValues(alpha: 0.25)
                          : Colors.black.withValues(alpha: 0.08),
                      blurRadius: isSelected ? 22 : 10,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: layer.tint.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(layer.icon, size: 19, color: layer.tint),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            layer.badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: layer.tint,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            layer.shortTab,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.label,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: layer.tint,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveDetail(HigColors c) {
    final step = _layers[_activeLayer];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: HigMotion.easeOut,
      switchOutCurve: HigMotion.easeOut,
      child: Column(
        key: ValueKey(step.shortTab),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: step.tint.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              step.badge,
              style: TextStyle(
                color: step.tint,
                fontSize: 12.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            step.title,
            style: TextStyle(
              color: c.label,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.45,
              height: 1.24,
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
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: c.surfaceWell,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(CupertinoIcons.sparkles, size: 15, color: step.tint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    step.tip,
                    style: TextStyle(
                      color: c.label,
                      fontSize: 13.4,
                      fontWeight: FontWeight.w600,
                    ),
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
