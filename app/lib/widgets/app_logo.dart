import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// Precision optical-instrument brand mark for CattleWeight.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 38,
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
      decoration: BoxDecoration(
        color: c.isDark ? const Color(0xFF151C28) : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(
          color: c.isDark ? c.borderHover : const Color(0xFF1E293B),
          width: 1.0,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            CupertinoIcons.viewfinder,
            color: c.isDark ? c.label : Colors.white,
            size: size * 0.56,
          ),
          Container(
            width: size * 0.14,
            height: size * 0.14,
            decoration: BoxDecoration(
              color: c.accent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 11),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'CattleWeight',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.label,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.45,
                ),
              ),
              Text(
                'OPTICAL BIOMETRY',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HigTypography.mono(
                  color: c.tertiaryLabel,
                  fontSize: 9.8,
                  letterSpacing: 0.9,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
