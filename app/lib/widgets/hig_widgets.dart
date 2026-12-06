import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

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

/// Interactive Photogrammetric Particle & Spiderweb Network Backdrop.
/// Preserves the computer-vision point-cloud / triangulation mesh identity
/// with spring-damped cursor repulsion and zero intrusive cursor circles.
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
    _particles = List.generate(96, (_) {
      return _Particle(
        anchorRx: rng.nextDouble(),
        anchorRy: rng.nextDouble(),
        radius: 1.4 + rng.nextDouble() * 1.5,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.38 + rng.nextDouble() * 0.58,
      );
    });
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final nextTime = elapsed.inMicroseconds / 1000000.0;
    final dt = (nextTime - _time).clamp(0.0, 0.05);
    _time = nextTime;
    if (_lastSize == Size.zero) return;

    const repelRadius = 170.0;
    const repelForce = 2450.0;
    const springK = 5.0;
    const damping = 0.86;

    for (final p in _particles) {
      final homeX =
          p.anchorRx * _lastSize.width +
          math.sin(_time * p.speed + p.phase) * 13.0;
      final homeY =
          p.anchorRy * _lastSize.height +
          math.cos(_time * p.speed * 0.85 + p.phase) * 13.0;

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
    // Restrained optical top-horizon illumination (no heavy gradient blobs).
    final horizonPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.88),
        radius: 0.95,
        colors: [
          colors.accent.withValues(alpha: colors.isDark ? 0.065 : 0.04),
          colors.canvas.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, horizonPaint);

    final ptr = pointer;
    final baseDotColor = colors.isDark
        ? const Color(0xFFCBD5E1)
        : const Color(0xFF334155);
    final webBaseColor = colors.isDark
        ? const Color(0xFF64748B)
        : const Color(0xFF64748B);
    final linePaint = Paint()..strokeWidth = 0.85;
    const maxLinkDist = 150.0;

    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      if (!p.initialized) continue;

      var pBoost = 0.0;
      if (ptr != null) {
        final dPtr = (Offset(p.x, p.y) - ptr).distance;
        if (dPtr < 220) {
          pBoost = 1.0 - dPtr / 220.0;
        }
        if (dPtr < 145) {
          final ptrAlpha =
              (1.0 - dPtr / 145.0) * (colors.isDark ? 0.30 : 0.22);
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
          final baseAlpha = proximity * (colors.isDark ? 0.19 : 0.14);
          final energizedAlpha = proximity * pBoost * 0.34;
          final lineColor =
              Color.lerp(webBaseColor, colors.accent, pBoost * 0.7)!
                  .withValues(
                    alpha: (baseAlpha + energizedAlpha).clamp(0.0, 0.55),
                  );
          linePaint.color = lineColor;
          canvas.drawLine(Offset(p.x, p.y), Offset(q.x, q.y), linePaint);
        }
      }

      final dotAlpha = (colors.isDark ? 0.36 : 0.28) + pBoost * 0.45;
      final dotColor = Color.lerp(baseDotColor, colors.accent, pBoost * 0.65)!
          .withValues(alpha: dotAlpha.clamp(0.0, 0.90));
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.radius + pBoost * 0.9,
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
    this.offsetY = 10,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 340 + delayMs),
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

/// Precision Monospace Telemetry Pill (`JetBrains Mono`).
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
      decoration: BoxDecoration(
        color: tint != null ? tint!.withValues(alpha: 0.10) : c.surfaceWell,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tint != null ? tint!.withValues(alpha: 0.28) : c.separator,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6.5,
              height: 6.5,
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
              style: HigTypography.mono(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial & Technical Page Header with optional Monospace Index Eyebrow.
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
      padding: const EdgeInsets.only(bottom: 32),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        runSpacing: 16,
        spacing: 24,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 2,
                        color: c.accent,
                      ),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Text(
                          eyebrow!.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HigTypography.mono(
                            color: c.accent,
                            fontSize: 12,
                            letterSpacing: 0.85,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.1,
                    height: 1.14,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 16.5,
                      height: 1.56,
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

/// Machined Smoked-Graphite Card Section with thin hairline dividers.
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
            thickness: 0.8,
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
            padding: const EdgeInsets.only(left: 2, bottom: 9),
            child: Text(
              widget.header!.toUpperCase(),
              style: HigTypography.mono(
                color: c.secondaryLabel,
                fontSize: 11.2,
                letterSpacing: 0.75,
              ),
            ),
          ),
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _hovered ? c.borderHover : c.separator,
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
            padding: const EdgeInsets.only(left: 2, top: 8),
            child: Text(
              widget.footer!,
              style: TextStyle(
                color: c.tertiaryLabel,
                fontSize: 12.2,
                height: 1.45,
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

/// Telemetry Metric Card with tabular figures and crisp border hierarchy.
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
          duration: const Duration(milliseconds: 160),
          transform: Matrix4.translationValues(0, _hovered ? -1.5 : 0, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _hovered ? c.borderHover : c.separator,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.label.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HigTypography.mono(
                              color: c.tertiaryLabel,
                              fontSize: 11.5,
                              letterSpacing: 0.65,
                            ),
                          ),
                        ),
                        Icon(widget.icon, size: 16, color: widget.tint),
                      ],
                    ),
                    const SizedBox(height: 12),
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
                                  duration: const Duration(milliseconds: 620),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, val, _) => Text(
                                    val.toStringAsFixed(widget.decimals),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w700,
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
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                        if (widget.unit != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            widget.unit!,
                            style: HigTypography.mono(
                              color: c.secondaryLabel,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (widget.caption != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 13.2,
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

/// High-Contrast Architectural Action Button.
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

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final disabled = widget.onPressed == null;
    final scale = disabled ? 1.0 : (_pressed ? 0.985 : 1.0);

    final Color bg;
    final Color fg;
    Border? border;

    if (disabled) {
      bg = c.tertiaryFill;
      fg = c.tertiaryLabel;
      border = Border.all(color: c.separator);
    } else if (widget.destructive) {
      bg = widget.secondary ? c.red.withValues(alpha: 0.12) : c.red;
      fg = widget.secondary ? c.red : Colors.white;
      if (widget.secondary) {
        border = Border.all(color: c.red.withValues(alpha: 0.35));
      }
    } else if (widget.secondary) {
      bg = _hovered ? c.cardElevated : c.tertiaryFill;
      fg = c.label;
      border = Border.all(color: _hovered ? c.borderHover : c.separator);
    } else if (widget.accentFill) {
      bg = _hovered ? c.cyan : c.accent;
      fg = c.isDark ? const Color(0xFF07111A) : Colors.white;
    } else {
      bg = c.isDark
          ? (_hovered ? Colors.white : const Color(0xFFF1F5F9))
          : (_hovered ? const Color(0xFF1E293B) : const Color(0xFF0F172A));
      fg = c.isDark ? const Color(0xFF0A0D12) : Colors.white;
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
          duration: const Duration(milliseconds: 110),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: widget.height,
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 22),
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
                  const SizedBox(width: 9),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
                    ),
                  ),
                ),
                if (widget.trailingIcon != null) ...[
                  const SizedBox(width: 9),
                  Icon(widget.trailingIcon, size: 16, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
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

/// Smooth animated cubic Bezier spline graph.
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
    const padL = 42.0;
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
      ..strokeWidth = 0.8;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3.0;
      final y = padT + chartH * (1.0 - frac);
      canvas.drawLine(
        Offset(padL, y),
        Offset(size.width - padR, y),
        gridPaint,
      );
      final kgVal = baseMin + span * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: kgVal.toStringAsFixed(0),
          style: HigTypography.mono(
            color: colors.tertiaryLabel,
            fontSize: 10.2,
          ),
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
            colors.accent.withValues(alpha: 0.18 * progress),
            colors.accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(padL, padT, chartW, chartH)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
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
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: 0.32)),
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
              style: TextStyle(color: c.label, fontSize: 13, height: 1.38),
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
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
          decoration: BoxDecoration(
            color: c.cardSolid.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(16),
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

/// Asymmetric Bento Architecture Tile with calibrated graphite contrast,
/// optional monospace coordinate index (`01 // MODULE`), and subtle top hairline.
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
    final effectiveEyebrow = widget.monoIndex ?? widget.eyebrow;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(
            0,
            (_hovered && widget.onTap != null) ? -2 : 0,
            0,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: c.isDark
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x0A0F172A),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.recessed ? c.surfaceWell : c.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _hovered ? c.borderHover : c.separator,
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.accentTopRule)
                        Container(
                          height: 2.5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                c.accent.withValues(alpha: 0.85),
                                c.accent.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      Padding(
                        padding: widget.padding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (effectiveEyebrow != null ||
                                widget.title != null ||
                                widget.trailing != null) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (effectiveEyebrow != null) ...[
                                          Text(
                                            effectiveEyebrow.toUpperCase(),
                                            style: HigTypography.mono(
                                              color: widget.monoIndex != null
                                                  ? c.accent
                                                  : c.tertiaryLabel,
                                              fontSize: 11.8,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                        ],
                                        if (widget.title != null)
                                          Text(
                                            widget.title!,
                                            style: TextStyle(
                                              color: c.label,
                                              fontSize: 21.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.5,
                                              height: 1.24,
                                            ),
                                          ),
                                        if (widget.subtitle != null) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            widget.subtitle!,
                                            style: TextStyle(
                                              color: c.secondaryLabel,
                                              fontSize: 15.4,
                                              height: 1.58,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  ?widget.trailing,
                                ],
                              ),
                              const SizedBox(height: 22),
                            ],
                            widget.child,
                          ],
                        ),
                      ),
                    ],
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
            side: BorderSide(color: c.separator),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
            child: Padding(
              padding: const EdgeInsets.all(24),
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
                              'CREDITS · LICENSING · ATTRIBUTION',
                              style: HigTypography.mono(
                                color: c.accent,
                                fontSize: 10.8,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Project Authorship & Data Sources',
                              style: TextStyle(
                                color: c.label,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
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
                          size: 17,
                          color: c.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Developer
                          _CreditBlock(
                            index: '01 // DEVELOPER',
                            title: 'Muhammad Talal Khan',
                            body:
                                'End-to-end engineering of the CattleWeight system: classical DIP reference-sticker calibration, YOLOv8 segmentation & 9-keypoint pose training, Apple Depth Pro point-cloud integration, FastAPI backend, and cross-platform Flutter client.',
                          ),
                          const SizedBox(height: 12),

                          // 2. Dataset Attribution (Acme AI Ltd. — CC BY 4.0)
                          _CreditBlock(
                            index: '02 // DATASET ATTRIBUTION · CC BY 4.0',
                            title:
                                'Cattle Weight Detection Model + Dataset (12k~) — Acme AI Ltd.',
                            body:
                                'Original Creator & Publisher: Acme AI Ltd. (www.acmeai.tech), published on Kaggle (sadhliroomyprime) under the BMGF-LivestockWeight-CV initiative.\n'
                                'Subset Used: Side-view cattle photographs with reference stickers from Batches B3 (2,603 frames) and B4 (1,945 frames).\n'
                                'License: Creative Commons Attribution 4.0 International (CC BY 4.0).\n'
                                'Source: $datasetUrl',
                            actionLabel: 'Copy Dataset URL',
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

                          // 3. Methodological Reference
                          _CreditBlock(
                            index: '03 // METHODOLOGICAL REFERENCE',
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
                                      'Academic citation copied to clipboard.',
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
                  const SizedBox(height: 16),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.separator),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  index,
                  style: HigTypography.mono(
                    color: c.tertiaryLabel,
                    fontSize: 10.4,
                    letterSpacing: 0.75,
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
                    size: 13,
                    color: c.accent,
                  ),
                  label: Text(
                    actionLabel!,
                    style: HigTypography.mono(
                      color: c.accent,
                      fontSize: 10.8,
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
              fontSize: 14.8,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            body,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 12.8,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
