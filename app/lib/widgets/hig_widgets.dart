import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// Ambient drifting aurora mesh backdrop behind glassmorphic surfaces.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: c.canvas),
        AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = _ctrl.value;
            return CustomPaint(
              painter: _AuroraPainter(progress: t, colors: c),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.progress, required this.colors});

  final double progress;
  final HigColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final alphaScale = colors.isDark ? 1.0 : 0.55;
    void drawOrb(Offset center, double radius, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha * alphaScale),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    final dx = math.sin(progress * math.pi) * 45;
    final dy = math.cos(progress * math.pi) * 35;

    drawOrb(
      Offset(size.width * 0.14 + dx, size.height * 0.16 + dy),
      size.shortestSide * 0.52,
      colors.accent,
      0.22,
    );
    drawOrb(
      Offset(size.width * 0.86 - dx, size.height * 0.24 - dy),
      size.shortestSide * 0.46,
      colors.indigo,
      0.19,
    );
    drawOrb(
      Offset(size.width * 0.62 + dy, size.height * 0.86 - dx * 0.6),
      size.shortestSide * 0.48,
      colors.cyan,
      0.14,
    );
    drawOrb(
      Offset(size.width * 0.25 - dy, size.height * 0.82 + dx * 0.5),
      size.shortestSide * 0.36,
      colors.amber,
      0.10,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.colors.isDark != colors.isDark;
}

/// Smooth staggered entrance animation wrapper.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 16,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 460 + delayMs),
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

/// Expressive page header with gradient eyebrow badge, title, subtitle, and actions.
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
                if (eyebrow != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          c.accent.withValues(alpha: 0.20),
                          c.indigo.withValues(alpha: 0.16),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: c.accent.withValues(alpha: 0.35),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      eyebrow!.toUpperCase(),
                      style: TextStyle(
                        color: c.isDark ? c.cyan : c.accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    height: 1.12,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14.5,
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

/// True frosted glassmorphic container with BackdropFilter blur & specular border.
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

    final borderGlow = _hovered
        ? (widget.glowColor ?? c.accent).withValues(alpha: 0.45)
        : c.separator;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.header != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 9),
            child: Text(
              widget.header!.toUpperCase(),
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.75,
              ),
            ),
          ),
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: double.infinity,
                padding: widget.padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: c.isDark
                        ? [
                            Colors.white.withValues(alpha: _hovered ? 0.10 : 0.08),
                            Colors.white.withValues(alpha: 0.03),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.88),
                            Colors.white.withValues(alpha: 0.70),
                          ],
                  ),
                  border: Border.all(color: borderGlow, width: 1.1),
                  boxShadow: [
                    BoxShadow(
                      color: (widget.glowColor ?? Colors.black).withValues(
                        alpha: c.isDark ? (_hovered ? 0.22 : 0.16) : 0.06,
                      ),
                      blurRadius: _hovered ? 26 : 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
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
            padding: const EdgeInsets.only(left: 4, top: 8),
            child: Text(
              widget.footer!,
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

/// Interactive glass row with glowing icon badge.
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
    final badgeColor = iconTint ?? (destructive ? c.red : c.accent);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    badgeColor.withValues(alpha: 0.24),
                    badgeColor.withValues(alpha: 0.10),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
              ),
              child: Icon(icon, size: 18, color: badgeColor),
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
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 12.8,
                      height: 1.3,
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

/// Glass summary metric card with hover lift & animated numeric count-up.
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
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final double? numericValue;
  final int decimals;
  final String? unit;
  final String? caption;

  @override
  State<HigStatCard> createState() => _HigStatCardState();
}

class _HigStatCardState extends State<HigStatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: c.isDark
                      ? [
                          widget.tint.withValues(alpha: _hovered ? 0.16 : 0.10),
                          Colors.white.withValues(alpha: 0.03),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.92),
                          widget.tint.withValues(alpha: 0.06),
                        ],
                ),
                border: Border.all(
                  color: _hovered
                      ? widget.tint.withValues(alpha: 0.55)
                      : c.separator,
                  width: 1.1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: widget.tint.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(widget.icon, size: 17, color: widget.tint),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                                duration: const Duration(milliseconds: 750),
                                curve: Curves.easeOutCubic,
                                builder: (_, val, _) => Text(
                                  val.toStringAsFixed(widget.decimals),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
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
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                ),
                              ),
                      ),
                      if (widget.unit != null) ...[
                        const SizedBox(width: 5),
                        Text(
                          widget.unit!,
                          style: TextStyle(
                            color: widget.tint,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (widget.caption != null) ...[
                    const SizedBox(height: 5),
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
    );
  }
}

/// Interactive gradient button with hover lift, press spring, and glow shadow.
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
    final scale = disabled ? 1.0 : (_pressed ? 0.97 : (_hovered ? 1.018 : 1.0));

    final Gradient? grad = disabled || widget.secondary
        ? null
        : (widget.destructive
              ? LinearGradient(colors: [c.red, const Color(0xFFBE123C)])
              : c.buttonGradient);

    final Color flatBg = disabled
        ? c.tertiaryFill
        : (widget.destructive
              ? c.red.withValues(alpha: 0.14)
              : c.accent.withValues(alpha: c.isDark ? 0.15 : 0.10));

    final Color fg = disabled
        ? c.tertiaryLabel
        : (widget.secondary
              ? (widget.destructive ? c.red : (c.isDark ? c.label : c.accent))
              : Colors.white);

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
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: grad,
              color: grad == null ? flatBg : null,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: disabled
                    ? c.separator
                    : (widget.secondary
                          ? (widget.destructive
                                ? c.red.withValues(alpha: 0.4)
                                : c.accent.withValues(alpha: 0.35))
                          : Colors.white.withValues(alpha: 0.24)),
              ),
              boxShadow: (!disabled && !widget.secondary)
                  ? [
                      BoxShadow(
                        color: (widget.destructive ? c.red : c.accent)
                            .withValues(alpha: _hovered ? 0.42 : 0.25),
                        blurRadius: _hovered ? 20 : 12,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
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
}

/// Live animated 4-bar Password Strength Detector (Zero Green!).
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
      3 => ('Good', c.cyan),
      _ => ('Strong', c.indigo),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  height: 5,
                  decoration: BoxDecoration(
                    color: (password.isNotEmpty && i < score)
                        ? tint
                        : c.separator,
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: (password.isNotEmpty && i < score)
                        ? [
                            BoxShadow(
                              color: tint.withValues(alpha: 0.45),
                              blurRadius: 6,
                            ),
                          ]
                        : null,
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
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _ReqChip(label: '8+ chars', met: hasLen),
            _ReqChip(label: 'Uppercase', met: hasUpper),
            _ReqChip(label: 'Number', met: hasDigit),
            _ReqChip(label: 'Symbol', met: hasSpecial),
          ],
        ),
      ],
    );
  }
}

class _ReqChip extends StatelessWidget {
  const _ReqChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final activeColor = c.cyan;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: met
            ? activeColor.withValues(alpha: 0.16)
            : c.tertiaryFill,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: met ? activeColor.withValues(alpha: 0.45) : c.separator,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met
                ? CupertinoIcons.checkmark_alt_circle_fill
                : CupertinoIcons.circle,
            size: 12,
            color: met ? activeColor : c.tertiaryLabel,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: met ? c.label : c.tertiaryLabel,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Smooth animated cubic Bezier area spline graph for cattle weights.
class AnimatedWeightSplineChart extends StatelessWidget {
  const AnimatedWeightSplineChart({
    super.key,
    required this.values,
    this.labels = const [],
    this.height = 175,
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
            'Weigh cattle to populate live weight trend analytics.',
            style: TextStyle(color: c.secondaryLabel, fontSize: 13),
          ),
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 900),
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
    const padR = 16.0;
    const padT = 18.0;
    const padB = 20.0;
    final chartW = math.max(10.0, size.width - padL - padR);
    final chartH = math.max(10.0, size.height - padT - padB);

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = math.max(12.0, (maxV - minV) * 1.25);
    final baseMin = ((minV + maxV) / 2.0) - span / 2.0;

    // Subtle horizontal grid lines + kg axis labels
    final gridPaint = Paint()
      ..color = colors.separator.withValues(alpha: 0.55)
      ..strokeWidth = 0.8;

    for (var i = 0; i <= 3; i++) {
      final frac = i / 3.0;
      final y = padT + chartH * (1.0 - frac);
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), gridPaint);
      final kgVal = baseMin + span * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: kgVal.toStringAsFixed(0),
          style: TextStyle(
            color: colors.tertiaryLabel,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final fx = values.length == 1 ? 0.5 : i / (values.length - 1);
      final fy = ((values[i] - baseMin) / span).clamp(0.05, 0.95);
      final animatedFy = fy * progress;
      pts.add(Offset(padL + fx * chartW, padT + chartH * (1.0 - animatedFy)));
    }

    if (pts.length == 1) {
      canvas.drawCircle(pts.first, 6, Paint()..color = colors.cyan);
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

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          colors.accent.withValues(alpha: 0.34 * progress),
          colors.indigo.withValues(alpha: 0.12 * progress),
          colors.accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(padL, padT, chartW, chartH));
    canvas.drawPath(fillPath, areaPaint);

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [colors.accent, colors.indigo, colors.cyan],
      ).createShader(Rect.fromLTWH(padL, padT, chartW, chartH));
    canvas.drawPath(path, strokePaint);

    for (final pt in pts) {
      canvas.drawCircle(
        pt,
        6.5,
        Paint()..color = colors.accent.withValues(alpha: 0.28),
      );
      canvas.drawCircle(pt, 3.8, Paint()..color = colors.cyan);
    }
  }

  @override
  bool shouldRepaint(covariant _SplineChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values;
}

/// Subtle tinted glass alert banner.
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
    final tint = isError ? c.red : c.cyan;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: tint.withValues(alpha: 0.36)),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? CupertinoIcons.exclamationmark_triangle_fill
                : CupertinoIcons.sparkles,
            color: tint,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: c.label,
                fontSize: 13.2,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated pulsing AI scanner modal for 'Calculating dimensions...' & 'Estimating weight...'.
class HigLoadingCard extends StatefulWidget {
  const HigLoadingCard({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  State<HigLoadingCard> createState() => _HigLoadingCardState();
}

class _HigLoadingCardState extends State<HigLoadingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          decoration: BoxDecoration(
            color: c.cardSolid.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.accent.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: c.accent.withValues(alpha: 0.28),
                blurRadius: 32,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) => Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: c.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: c.accent.withValues(
                          alpha: 0.25 + 0.35 * _pulse.value,
                        ),
                        blurRadius: 14 + 16 * _pulse.value,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: CupertinoActivityIndicator(
                      color: Colors.white,
                      radius: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: c.label,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  widget.subtitle!,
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
