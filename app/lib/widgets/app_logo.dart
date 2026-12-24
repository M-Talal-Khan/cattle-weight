import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// KiloMoo Brand Mark & Wordmark using the custom transparent RGBA icon.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 40,
    this.showWordmark = false,
    this.onDark = false,
  });

  final double size;
  final bool showWordmark;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final titleColor = onDark ? Colors.white : c.label;
    final subColor = onDark ? const Color(0xFFB4C3DC) : c.secondaryLabel;

    final mark = SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/brand/kilomoo_logo.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'KiloMoo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HigTypography.heading(
                  color: titleColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  height: 1.08,
                ),
              ),
              Text(
                'Smart Cattle Scale',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: subColor,
                  fontSize: 11.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
