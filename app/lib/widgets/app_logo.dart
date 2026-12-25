import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// KiloMoo Brand Mark & Wordmark using the custom transparent RGBA icon.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 40,
    this.showWordmark = false,
    this.showSubtitle = true,
  });

  final double size;
  final bool showWordmark;
  final bool showSubtitle;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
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
        SizedBox(width: showSubtitle ? 11 : 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'KiloMoo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.label,
                  fontSize: showSubtitle ? 19 : 17.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.1,
                ),
              ),
              if (showSubtitle)
                Text(
                  'Smart Cattle Scale',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 11.8,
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
