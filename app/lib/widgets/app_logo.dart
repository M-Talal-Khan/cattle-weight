import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// Isolated, non-cropped brand mark widget for CattleWeight.
/// When your custom logo file is ready, place it at `app/assets/logo.png`
/// and swap the inner Icon with `Image.asset('assets/logo.png', fit: BoxFit.contain)`
/// so it always scales cleanly with zero cropping.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 44,
    this.showWordmark = false,
  });

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final mark = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: c.primaryGradient,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.32),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: c.accent.withValues(alpha: 0.38),
            blurRadius: 18,
            spreadRadius: -2,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.contain,
        child: Icon(
          CupertinoIcons.viewfinder_circle,
          color: Colors.white,
          size: size,
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [
                    c.label,
                    c.isDark ? c.cyan : c.accent,
                  ],
                ).createShader(bounds),
                child: const Text(
                  'CattleWeight',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Text(
                'AI Vision Scale',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
