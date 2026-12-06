import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// Clean, monochrome hardware-style brand mark (Antigravity / Samsung restraint).
/// Replace the inner FittedBox with `Image.asset('assets/logo.png', fit: BoxFit.contain)`
/// once your custom logo is ready — scales cleanly with zero cropping.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 42,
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
      padding: EdgeInsets.all(size * 0.18),
      decoration: BoxDecoration(
        color: c.isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0B0F19),
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      child: FittedBox(
        fit: BoxFit.contain,
        child: Icon(
          CupertinoIcons.viewfinder,
          color: c.isDark ? const Color(0xFF090A0F) : Colors.white,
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
              Text(
                'CattleWeight',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.label,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.45,
                ),
              ),
              Text(
                'Vision Scale',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 11.5,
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
