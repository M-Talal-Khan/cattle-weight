import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/apple_hig.dart';

class _Particle {
  _Particle({
    required this.anchorRx,
    required this.anchorRy,
    required this.radius,
    required this.phase,
    required this.speed,
  });

  final double anchorRx;
  final double anchorRy;
  final double radius;
  final double phase;
  final double speed;

  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  bool initialized = false;
}

/// Antigravity-inspired interactive Mouse-Repulsion Particle Field backdrop.
/// Particles float gently in space and noticeably push away with spring physics
/// whenever the cursor moves across the viewport.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final List<_Particle> _particles;
  Offset? _pointer;
  double _time = 0.0;
  Size _lastSize = Size.zero;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _particles = List.generate(98, (_) {
      return _Particle(
        anchorRx: rng.nextDouble(),
        anchorRy: rng.nextDouble(),
        radius: 1.6 + rng.nextDouble() * 1.8,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.42 + rng.nextDouble() * 0.65,
      );
    });
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final nextTime = elapsed.inMicroseconds / 1000000.0;
    final dt = (nextTime - _time).clamp(0.0, 0.05);
    _time = nextTime;
    if (_lastSize == Size.zero) return;

    const repelRadius = 175.0;
    const repelForce = 2600.0;
    const springK = 5.2;
    const damping = 0.86;

    for (final p in _particles) {
      final homeX =
          p.anchorRx * _lastSize.width +
          math.sin(_time * p.speed + p.phase) * 14.0;
      final homeY =
          p.anchorRy * _lastSize.height +
          math.cos(_time * p.speed * 0.85 + p.phase) * 14.0;

      if (!p.initialized) {
        p.x = homeX;
        p.y = homeY;
        p.initialized = true;
      }

      var ax = (homeX - p.x) * springK;
      var ay = (homeY - p.y) * springK;

      final ptr = _pointer;
      if (ptr != null) {
        final dx = p.x - ptr.dx;
        final dy = p.y - ptr.dy;
        final distSq = dx * dx + dy * dy;
        if (distSq > 0.1 && distSq < repelRadius * repelRadius) {
          final dist = math.sqrt(distSq);
          final falloff = 1.0 - (dist / repelRadius);
          final push = repelForce * falloff * falloff;
          ax += (dx / dist) * push;
          ay += (dy / dist) * push;
        }
      }

      p.vx = (p.vx + ax * dt) * damping;
      p.vy = (p.vy + ay * dt) * damping;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (e) => _pointer = e.localPosition,
      onPointerMove: (e) => _pointer = e.localPosition,
      child: MouseRegion(
        onExit: (_) => _pointer = null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _lastSize = Size(constraints.maxWidth, constraints.maxHeight);
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: c.canvas),
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _ParticleFieldPainter(
                      particles: _particles,
                      pointer: _pointer,
                      colors: c,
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

class _ParticleFieldPainter extends CustomPainter {
  _ParticleFieldPainter({
    required this.particles,
    required this.pointer,
    required this.colors,
  });

  final List<_Particle> particles;
  final Offset? pointer;
  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    // Very subtle architectural top-center ambient vignette (Samsung/Oppo style)
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.75),
        radius: 0.9,
        colors: [
          colors.accent.withValues(alpha: colors.isDark ? 0.09 : 0.05),
          colors.canvas.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glowPaint);

    final ptr = pointer;
    final baseDotColor = colors.isDark
        ? const Color(0xFFE2E8F0)
        : const Color(0xFF334155);
    final webBaseColor = colors.isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF475569);
    final linePaint = Paint()..strokeWidth = 0.95;
    const maxLinkDist = 152.0;

    // 1. Ambient & cursor-energized geometric spiderweb / plexus mesh
    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      if (!p.initialized) continue;

      var pBoost = 0.0;
      if (ptr != null) {
        final dPtr = (Offset(p.x, p.y) - ptr).distance;
        if (dPtr < 230) {
          pBoost = 1.0 - dPtr / 230.0;
        }
        // Direct spiderweb tether to cursor when within 150px
        if (dPtr < 150) {
          final ptrAlpha = (1.0 - dPtr / 150.0) * (colors.isDark ? 0.38 : 0.28);
          linePaint.color = colors.accent.withValues(alpha: ptrAlpha);
          canvas.drawLine(Offset(p.x, p.y), ptr, linePaint);
        }
      }

      for (var j = i + 1; j < particles.length; j++) {
        final q = particles[j];
        if (!q.initialized) continue;
        final dx = p.x - q.x;
        final dy = p.y - q.y;
        final distSq = dx * dx + dy * dy;
        if (distSq < maxLinkDist * maxLinkDist) {
          final dist = math.sqrt(distSq);
          final proximity = 1.0 - (dist / maxLinkDist);
          final baseAlpha = proximity * (colors.isDark ? 0.22 : 0.16);
          final energizedAlpha = proximity * pBoost * 0.42;
          final lineColor = Color.lerp(webBaseColor, colors.accent, pBoost * 0.75)!
              .withValues(alpha: (baseAlpha + energizedAlpha).clamp(0.0, 0.65));
          linePaint.color = lineColor;
          canvas.drawLine(Offset(p.x, p.y), Offset(q.x, q.y), linePaint);
        }
      }

      final dotAlpha = (colors.isDark ? 0.42 : 0.34) + pBoost * 0.50;
      final dotColor = Color.lerp(baseDotColor, colors.accent, pBoost * 0.65)!
          .withValues(alpha: dotAlpha.clamp(0.0, 0.95));
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.radius + pBoost * 1.1,
        Paint()..color = dotColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticleFieldPainter oldDelegate) => true;
}

/// Smooth staggered entrance animation wrapper.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 12,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 380 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Clean architectural page header (no fake AI badges or gradients).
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 14,
        spacing: 16,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14,
                      height: 1.4,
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

/// Clean smoked-glass card with subtle BackdropFilter blur & thin hairline border.
class HigSection extends StatefulWidget {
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
  State<HigSection> createState() => _HigSectionState();
}

class _HigSectionState extends State<HigSection> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final items = <Widget>[];
    for (var i = 0; i < widget.children.length; i++) {
      items.add(widget.children[i]);
      if (i < widget.children.length - 1) {
        items.add(
          Divider(
            height: 1,
            thickness: 0.7,
            indent: 18,
            endIndent: 18,
            color: c.separator,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.header != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              widget.header!,
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
          ),
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _hovered
                        ? (c.isDark ? Colors.white24 : const Color(0xFFCBD5E1))
                        : c.separator,
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: items,
                ),
              ),
            ),
          ),
        ),
        if (widget.footer != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 7),
            child: Text(
              widget.footer!,
              style: TextStyle(
                color: c.tertiaryLabel,
                fontSize: 12.2,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

/// Clean minimal row without cartoon icon boxes.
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 18,
              color: destructive ? c.red : c.secondaryLabel,
            ),
            const SizedBox(width: 13),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 12.5,
                      height: 1.35,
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
              size: 14,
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

/// Restrained Samsung/Oppo-style summary card with clean typography & subtle glass.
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
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _hovered
                      ? (c.isDark ? Colors.white24 : const Color(0xFFCBD5E1))
                      : c.separator,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 12.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: widget.numericValue != null
                            ? TweenAnimationBuilder<double>(
                                tween: Tween(
                                  begin: 0,
                                  end: widget.numericValue!,
                                ),
                                duration: const Duration(milliseconds: 650),
                                curve: Curves.easeOutCubic,
                                builder: (_, val, _) => Text(
                                  val.toStringAsFixed(widget.decimals),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              )
                            : Text(
                                widget.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.6,
                                ),
                              ),
                      ),
                      if (widget.unit != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          widget.unit!,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (widget.caption != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      widget.caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.tertiaryLabel,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

/// Crisp high-contrast monochrome hardware button (Antigravity / Samsung style).
class HigButton extends StatefulWidget {
  const HigButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.secondary = false,
    this.destructive = false,
    this.expand = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool destructive;
  final bool expand;

  @override
  State<HigButton> createState() => _HigButtonState();
}

class _HigButtonState extends State<HigButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final disabled = widget.onPressed == null;
    final scale = disabled ? 1.0 : (_pressed ? 0.98 : (_hovered ? 1.01 : 1.0));

    final Color bg;
    final Color fg;
    if (disabled) {
      bg = c.tertiaryFill;
      fg = c.tertiaryLabel;
    } else if (widget.destructive) {
      bg = widget.secondary ? c.red.withValues(alpha: 0.12) : c.red;
      fg = widget.secondary ? c.red : Colors.white;
    } else if (widget.secondary) {
      bg = _hovered ? c.separator : c.tertiaryFill;
      fg = c.label;
    } else {
      // Primary: crisp white pill on dark mode, deep ink on light mode
      bg = c.isDark
          ? (_hovered ? Colors.white : const Color(0xFFF1F5F9))
          : (_hovered ? const Color(0xFF1E293B) : const Color(0xFF0B0F19));
      fg = c.isDark ? const Color(0xFF090A0F) : Colors.white;
    }

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
        onTapCancel: disabled ? null : () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 46,
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(11),
              border: widget.secondary
                  ? Border.all(color: c.separator)
                  : null,
            ),
            child: Row(
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(iconOrNull(widget.icon), size: 16, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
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

  IconData? iconOrNull(IconData? ic) => ic;
}

/// Clean minimal 4-segment Password Strength Meter (Zero Green).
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
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 10,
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
        fontSize: 11.2,
        fontWeight: met ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}

/// Smooth animated cubic Bezier spline graph (restrained Cobalt/Monochrome stroke).
class AnimatedWeightSplineChart extends StatelessWidget {
  const AnimatedWeightSplineChart({
    super.key,
    required this.values,
    this.labels = const [],
    this.height = 170,
  });

  final List<double> values;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No weight measurements recorded yet.',
            style: TextStyle(color: c.tertiaryLabel, fontSize: 13),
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
    required this.progress,
    required this.colors,
  });

  final List<double> values;
  final double progress;
  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 40.0;
    const padR = 14.0;
    const padT = 16.0;
    const padB = 18.0;
    final chartW = math.max(10.0, size.width - padL - padR);
    final chartH = math.max(10.0, size.height - padT - padB);

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = math.max(12.0, (maxV - minV) * 1.25);
    final baseMin = ((minV + maxV) / 2.0) - span / 2.0;

    final gridPaint = Paint()
      ..color = colors.separator
      ..strokeWidth = 0.7;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3.0;
      final y = padT + chartH * (1.0 - frac);
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), gridPaint);
      final kgVal = baseMin + span * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: kgVal.toStringAsFixed(0),
          style: TextStyle(color: colors.tertiaryLabel, fontSize: 10.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final fx = values.length == 1 ? 0.5 : i / (values.length - 1);
      final fy = ((values[i] - baseMin) / span).clamp(0.05, 0.95) * progress;
      pts.add(Offset(padL + fx * chartW, padT + chartH * (1.0 - fy)));
    }

    if (pts.length == 1) {
      canvas.drawCircle(pts.first, 4.5, Paint()..color = colors.accent);
      return;
    }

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
            colors.accent.withValues(alpha: 0.20 * progress),
            colors.accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(padL, padT, chartW, chartH)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = colors.accent,
    );

    for (final pt in pts) {
      canvas.drawCircle(pt, 3.2, Paint()..color = colors.label);
    }
  }

  @override
  bool shouldRepaint(covariant _SplineChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values;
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: tint.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? CupertinoIcons.exclamationmark_circle
                : CupertinoIcons.checkmark_circle,
            color: tint,
            size: 17,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: c.label, fontSize: 13, height: 1.35),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
          decoration: BoxDecoration(
            color: c.cardSolid.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.separator),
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
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Asymmetric Bento Grid Card with smoked-glass blur, optional eyebrow/title, and hover lift.
class BentoTile extends StatefulWidget {
  const BentoTile({
    super.key,
    this.eyebrow,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.onTap,
  });

  final String? eyebrow;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  State<BentoTile> createState() => _BentoTileState();
}

class _BentoTileState extends State<BentoTile> {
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _hovered
                        ? (c.isDark ? Colors.white24 : const Color(0xFFCBD5E1))
                        : c.separator,
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.eyebrow != null ||
                        widget.title != null ||
                        widget.trailing != null) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.eyebrow != null) ...[
                                  Text(
                                    widget.eyebrow!.toUpperCase(),
                                    style: TextStyle(
                                      color: c.tertiaryLabel,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                ],
                                if (widget.title != null)
                                  Text(
                                    widget.title!,
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                if (widget.subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.subtitle!,
                                    style: TextStyle(
                                      color: c.secondaryLabel,
                                      fontSize: 13.2,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          ?widget.trailing,
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    widget.child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
