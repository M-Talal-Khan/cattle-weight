import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/apple_hig.dart';

/// Isolated brand mark widget for CattleWeight.
/// When your custom logo image is ready, drop it in `app/assets/logo.png`,
/// register it under `flutter: assets:` in `pubspec.yaml`, and replace [_Mark]
/// with `Image.asset('assets/logo.png', width: size, height: size)`.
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
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.accent, c.indigo],
        ),
        boxShadow: [
          BoxShadow(
            color: c.accent.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          CupertinoIcons.viewfinder_circle,
          color: Colors.white,
          size: size * 0.58,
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
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                'Precision Vision Scale',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 12,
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
