import 'package:flutter/cupertino.dart';

import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';

class StickerGuideScreen extends StatelessWidget {
  const StickerGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 40),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HigPageHeader(
                  title: 'Reference Sticker Guide',
                  subtitle:
                      'How the circular calibration marker converts camera pixels into true physical dimensions.',
                ),
                HigSection(
                  header: 'Recommended Field Marker Specification',
                  footer:
                      'Because body weight scales with 3D volume (∝ scale³), a rigid, flat disc dramatically reduces edge-warping error compared to a flexible paper sticker.',
                  children: [
                    HigRow(
                      icon: CupertinoIcons.resize,
                      iconTint: c.accent,
                      title: 'Minimum 10.0 cm Diameter',
                      subtitle:
                          'Larger pixel radius minimizes boundary quantization error at 3–5 m camera distance.',
                    ),
                    HigRow(
                      icon: CupertinoIcons.paintbrush_fill,
                      iconTint: c.amber,
                      title: 'Dark / Golden Yellow Surface',
                      subtitle:
                          'Maintains strong chromatic saturation outdoors in both direct sun and shade without blending into brown hide.',
                    ),
                    HigRow(
                      icon: CupertinoIcons.layers_alt_fill,
                      iconTint: c.indigo,
                      title: 'Stiff / Rigid Backing',
                      subtitle:
                          'Mount on rigid card, acrylic, or foam board so the circle stays flat and never bends into an ellipse on curved flanks.',
                    ),
                    HigRow(
                      icon: CupertinoIcons.plus_circle_fill,
                      iconTint: c.red,
                      title: 'Center Red "+" Crosshair',
                      subtitle:
                          'Marks the exact geometric center; our DIP detector automatically bridges the 4 yellow quadrants.',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                HigSection(
                  header: 'Photography Checklist',
                  children: const [
                    HigRow(
                      icon: CupertinoIcons.camera_viewfinder,
                      title: '1. Full Side Profile (Perpendicular)',
                      subtitle:
                          'Stand 3–5 meters away perpendicular to the cow so head, hooves, withers, and pin bone are all visible in frame.',
                    ),
                    HigRow(
                      icon: CupertinoIcons.circle_grid_hex_fill,
                      title: '2. Place Marker on Mid-Flank / Barrel',
                      subtitle:
                          'Attach the rigid disc flat against the ribcage/flank facing the camera so it shares the cow’s exact depth plane.',
                    ),
                    HigRow(
                      icon: CupertinoIcons.checkmark_shield_fill,
                      title: '3. Verify the Green Ring Before Predicting',
                      subtitle:
                          'In Step 1 ("Calculating dimensions..."), confirm the green ring locks tightly onto your yellow disc before approving.',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
