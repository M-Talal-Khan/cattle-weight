import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

const _opticalBlue = Color(0xFF2563EB);

/// Real Cattle Before/After Vision Comparison Slider for the Overview Hero.
/// Left of the handle shows the original Zebu bull photograph; right of the
/// handle reveals the actual YOLOv8s-seg silhouette outline + classical DIP
/// reference-sticker lock produced by our trained pipeline.
class CowScanSlider extends StatefulWidget {
  const CowScanSlider({super.key});

  @override
  State<CowScanSlider> createState() => _CowScanSliderState();
}

class _CowScanSliderState extends State<CowScanSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  double _split = 0.48;
  bool _touched = false;
  bool _introStarted = false;
  bool _hovered = false;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _intro.addListener(() {
      if (_touched) return;
      setState(() {
        _split = 1.0 - 0.52 * Curves.easeOutCubic.transform(_intro.value);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_introStarted) return;
    _introStarted = true;
    if (!MediaQuery.of(context).disableAnimations) {
      _split = 1.0;
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  void _setSplit(double v) {
    _touched = true;
    _intro.stop();
    setState(() => _split = v.clamp(0.04, 0.96).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4.0 / 3.0,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final incPct = ((_split + 0.1).clamp(0.04, 0.96) * 100).round();
          final decPct = ((_split - 0.1).clamp(0.04, 0.96) * 100).round();
          return Semantics(
            slider: true,
            label:
                'Before and after cattle segmentation and sticker comparison',
            value: '${(_split * 100).round()} percent',
            increasedValue: '$incPct percent',
            decreasedValue: '$decPct percent',
            onIncrease: () => _setSplit(_split + 0.1),
            onDecrease: () => _setSplit(_split - 0.1),
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() {
                _hovered = false;
                _dragging = false;
              }),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _setSplit(d.localPosition.dx / w),
                onHorizontalDragStart: (_) => setState(() => _dragging = true),
                onHorizontalDragUpdate: (d) =>
                    _setSplit(d.localPosition.dx / w),
                onHorizontalDragEnd: (_) => setState(() => _dragging = false),
                onHorizontalDragCancel: () =>
                    setState(() => _dragging = false),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Left / Base: Original Bull Photograph
                      Image.asset(
                        'assets/hero/hero_bull_original.jpg',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),

                      // Right Clipped: Real YOLOv8-seg Outline + DIP Sticker Lock
                      ClipRect(
                        clipper: _RightOf(_split),
                        child: Image.asset(
                          'assets/hero/hero_bull_detected.jpg',
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        ),
                      ),

                      // Crisp Split Line
                      Positioned(
                        left: w * _split - 1.25,
                        top: 0,
                        bottom: 0,
                        width: 2.5,
                        child: const ColoredBox(color: Colors.white),
                      ),

                      // Tactile Drag Handle (scales smoothly on hover / drag)
                      Positioned(
                        left: w * _split - 22,
                        top: 0,
                        bottom: 0,
                        width: 44,
                        child: Center(
                          child: ExcludeSemantics(
                            child: AnimatedScale(
                              scale: _dragging
                                  ? 1.12
                                  : (_hovered ? 1.06 : 1.0),
                              duration: const Duration(milliseconds: 140),
                              curve: Curves.easeOutCubic,
                              child: const _Handle(),
                            ),
                          ),
                        ),
                      ),

                      if (_split > 0.24)
                        const Positioned(
                          top: 12,
                          left: 12,
                          child: _OverlayChip('Original'),
                        ),
                      if (_split < 0.76)
                        const Positioned(
                          top: 12,
                          right: 12,
                          child: _OverlayChip('Detected'),
                        ),
                    ],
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

class _RightOf extends CustomClipper<Rect> {
  _RightOf(this.split);
  final double split;

  @override
  Rect getClip(Size s) => Rect.fromLTRB(s.width * split, 0, s.width, s.height);

  @override
  bool shouldReclip(_RightOf old) => old.split != split;
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: const BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: Color(0x45000000),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(CupertinoIcons.chevron_left, size: 15, color: _opticalBlue),
        Icon(CupertinoIcons.chevron_right, size: 15, color: _opticalBlue),
      ],
    ),
  );
}

class _OverlayChip extends StatelessWidget {
  const _OverlayChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xBD0F172A),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white24),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
    ),
  );
}
