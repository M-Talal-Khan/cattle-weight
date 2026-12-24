import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'landing_screen.dart';
import 'technical_monograph_screen.dart';

/// Simple, everyday, layman-friendly About page for farmers, traders, and general users.
/// Deep formulas and CV pipeline details live on the separate TechnicalMonographScreen
/// (hosted at `/research` and linked by a small subtle button at the bottom).
class AboutScreen extends StatelessWidget {
  const AboutScreen({
    super.key,
    this.isPublic = false,
    this.onStartCapture,
    this.onOpenStickerGuide,
  });

  final bool isPublic;
  final VoidCallback? onStartCapture;
  final VoidCallback? onOpenStickerGuide;

  void _openTechnicalMonograph(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => TechnicalMonographScreen(
          isPublic: isPublic,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  Future<void> _copyResearchLink(BuildContext context) async {
    await Clipboard.setData(
      const ClipboardData(text: AppState.hostedResearchUrl),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Research link copied: https://kilomoo.vercel.app/research',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final isMobile = viewportW < 600;
    final horizontalPad = isMobile
        ? 16.0
        : (viewportW * 0.04).clamp(20.0, 48.0);

    final body = ListView(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        isMobile ? 20 : 38,
        horizontalPad,
        72,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Plain-Language Hero Overview
                FadeSlideIn(
                  child: HigPageHeader(
                    eyebrow: 'Smart Livestock Weighing',
                    title: 'About KiloMoo',
                    subtitle:
                        'KiloMoo turns an everyday phone camera into a gentle cattle scale and herd weight tracker — using a simple round yellow sticker placed on the animal\'s side.',
                    trailing: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        if (isPublic)
                          HigButton(
                            label: 'Get Started Free',
                            icon: CupertinoIcons.arrow_right,
                            expand: false,
                            height: isMobile ? 42 : 48,
                            onPressed: () => state.openAuth(register: true),
                          )
                        else ...[
                          if (onOpenStickerGuide != null)
                            HigButton(
                              label: 'Sticker Guide',
                              icon: CupertinoIcons.circle,
                              secondary: true,
                              expand: false,
                              height: isMobile ? 42 : 46,
                              onPressed: onOpenStickerGuide,
                            ),
                          if (onStartCapture != null)
                            HigButton(
                              label: 'Weigh With Photo',
                              icon: CupertinoIcons.viewfinder,
                              expand: false,
                              height: isMobile ? 42 : 46,
                              onPressed: onStartCapture,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),

                // 2. Why We Need Contactless Cattle Weighing
                FadeSlideIn(
                  delayMs: 50,
                  child: BentoTile(
                    eyebrow: 'Why KiloMoo Exists',
                    title: 'Why Weighing Cattle Is Hard on Most Farms',
                    subtitle:
                        'Knowing an animal\'s weight is essential for feeding, health, and fair trade — yet most farms and livestock markets still have to guess by eye.',
                    child: LayoutBuilder(
                      builder: (ctx, cns) {
                        final wide = cns.maxWidth >= 760;
                        final items = [
                          _ProblemCard(
                            icon: CupertinoIcons.money_dollar_circle,
                            tint: c.amber,
                            title: 'Heavy Scales Cost Thousands',
                            detail:
                                'Steel cattle weighbridges are expensive to buy, need flat concrete foundations, and cannot travel to grazing pastures or open markets.',
                          ),
                          _ProblemCard(
                            icon: CupertinoIcons.heart_slash,
                            tint: c.red,
                            title: 'Cages Stress & Injure Cattle',
                            detail:
                                'Forcing heavy bulls or pregnant cows onto narrow metal ramps causes panic, slipping, bruising, and handler injuries.',
                          ),
                          _ProblemCard(
                            icon: CupertinoIcons.stopwatch,
                            tint: c.indigo,
                            title: 'Chest Tapes Require Restraint',
                            detail:
                                'Wrapping a measuring tape tightly around a restless animal\'s chest is slow, risky, and impractical for regular herd checkups.',
                          ),
                        ];
                        if (!wide) {
                          return Column(
                            children: [
                              for (var i = 0; i < items.length; i++) ...[
                                items[i],
                                if (i < items.length - 1)
                                  const SizedBox(height: 12),
                              ],
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < items.length; i++) ...[
                              Expanded(child: items[i]),
                              if (i < items.length - 1)
                                const SizedBox(width: 14),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 3. Everyday Benefits for Farmers & Livestock Traders (2x2 Grid)
                FadeSlideIn(
                  delayMs: 90,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Practical Benefits',
                              style: TextStyle(
                                color: c.accent,
                                fontSize: 13.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'How KiloMoo Helps Farmers & Traders',
                              style: TextStyle(
                                color: c.label,
                                fontSize: isMobile ? 22 : 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      LayoutBuilder(
                        builder: (ctx, cns) {
                          final wide = cns.maxWidth >= 680;
                          final b1 = _BenefitTile(
                            icon: CupertinoIcons.cart_fill,
                            tint: c.accent,
                            title: 'Fair Market Buying & Selling',
                            detail:
                                'Check live weight in Kilograms (kg), Maunds / Mann (40 kg), Pounds (lb), or Quintals before negotiating prices at the farm gate or mandi.',
                          );
                          final b2 = _BenefitTile(
                            icon: CupertinoIcons.graph_circle_fill,
                            tint: c.cyan,
                            title: 'Catch Slow Feed Gain Early',
                            detail:
                                'Track Average Daily Gain (ADG) and progress toward target sale weights so weak feed rations or sick animals are spotted early.',
                          );
                          final b3 = _BenefitTile(
                            icon: CupertinoIcons.bandage_fill,
                            tint: c.amber,
                            title: 'Safer Medicine & Dewormer Dosing',
                            detail:
                                'Veterinary medicines and dewormers depend on body weight. Reliable estimates prevent wasteful over-dosing or ineffective under-dosing.',
                          );
                          final b4 = _BenefitTile(
                            icon: CupertinoIcons.doc_chart_fill,
                            tint: c.indigo,
                            title: 'Photo + Real Weights in One Place',
                            detail:
                                'Combine quick photo estimates with physical scale or tape weights you measured yourself, organized cleanly by ear tag and exportable to CSV.',
                          );
                          if (!wide) {
                            return Column(
                              children: [
                                b1,
                                const SizedBox(height: 12),
                                b2,
                                const SizedBox(height: 12),
                                b3,
                                const SizedBox(height: 12),
                                b4,
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: b1),
                                  const SizedBox(width: 16),
                                  Expanded(child: b2),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: b3),
                                  const SizedBox(width: 16),
                                  Expanded(child: b4),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 4. Three Ways to Weigh in KiloMoo (Photo Sticker + Chest Tape + Scale)
                FadeSlideIn(
                  delayMs: 115,
                  child: BentoTile(
                    eyebrow: 'Three Ways to Weigh',
                    title: 'Photo Sticker, Chest Tape & Physical Scale — Together',
                    subtitle:
                        'KiloMoo never locks you into just one method. Use contactless photos for fast routine weighing, and log tape-formula or scale checkups anytime.',
                    child: LayoutBuilder(
                      builder: (ctx, cns) {
                        final wide = cns.maxWidth >= 760;
                        final methods = [
                          _ProblemCard(
                            icon: CupertinoIcons.camera_viewfinder,
                            tint: c.accent,
                            title: '1. Photo + Yellow Sticker',
                            detail:
                                'Fastest and completely contactless. Stand 3–5 m away in open shade; confirm the green circle (or optionally adjust it by hand if bent) for a weight in seconds.',
                          ),
                          _ProblemCard(
                            icon: CupertinoIcons.resize_h,
                            tint: c.cyan,
                            title: '2. Built-In Chest Tape Formula',
                            detail:
                                'Have an ordinary cloth or fiberglass tape? Measure Heart Girth behind the forelegs and Shoulder-to-Pin Length — KiloMoo runs Schaeffer\'s formula automatically.',
                          ),
                          _ProblemCard(
                            icon: CupertinoIcons.gauge,
                            tint: c.amber,
                            title: '3. Physical Scale Checkups',
                            detail:
                                'Whenever you weigh an animal at a market weighbridge or farm scale, log the exact weight to anchor its official growth curve and compare photo accuracy.',
                          ),
                        ];
                        if (!wide) {
                          return Column(
                            children: [
                              for (var i = 0; i < methods.length; i++) ...[
                                methods[i],
                                if (i < methods.length - 1)
                                  const SizedBox(height: 12),
                              ],
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < methods.length; i++) ...[
                              Expanded(child: methods[i]),
                              if (i < methods.length - 1)
                                const SizedBox(width: 14),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 5. How Photo Weighing Works in 3 Simple Steps
                FadeSlideIn(
                  delayMs: 130,
                  child: BentoTile(
                    eyebrow: 'Photo Scale Guide',
                    title: 'Three Simple Steps on the Farm',
                    subtitle:
                        'The yellow sticker tells KiloMoo how far away the camera is, so it can measure the cow\'s real body size and roundness from one side photo.',
                    child: Column(
                      children: const [
                        _SimpleStepRow(
                          step: '1',
                          title: 'Place a flat round yellow sticker on the flank',
                          detail:
                              'Use a 20 cm matte yellow circle mounted on stiff card so it stays flat against the ribcage and is easy to spot.',
                        ),
                        SizedBox(height: 12),
                        _SimpleStepRow(
                          step: '2',
                          title: 'Take a clear side-view photo in open shade',
                          detail:
                              'Stand 3 to 5 meters straight to the side so the whole body (head to tail, hooves to back) fits cleanly with no other cattle behind.',
                        ),
                        SizedBox(height: 12),
                        _SimpleStepRow(
                          step: '3',
                          title: 'Confirm the green circle & save to your herd',
                          detail:
                              'KiloMoo highlights the sticker first so you can verify it, then estimates weight in seconds and logs it under the animal\'s ear tag.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 5. Quiet Author, Credits & Small Subtle Technical Link Footer
                FadeSlideIn(
                  delayMs: 160,
                  child: Container(
                    padding: EdgeInsets.all(isMobile ? 18 : 24),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: c.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Created By',
                                    style: TextStyle(
                                      color: c.accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Muhammad Talal Khan',
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Built to make reliable cattle weight estimation and herd growth tracking accessible to everyday farms, students, and researchers.',
                                    style: TextStyle(
                                      color: c.secondaryLabel,
                                      fontSize: 14,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Divider(height: 1, color: c.separator),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                              onPressed: () => CreditsModal.show(context),
                              icon: Icon(
                                CupertinoIcons.doc_text,
                                size: 14,
                                color: c.secondaryLabel,
                              ),
                              label: Text(
                                'Credits & Dataset License',
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: c.surfaceWell,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              onPressed: () => _openTechnicalMonograph(context),
                              icon: Icon(
                                CupertinoIcons.book,
                                size: 13.5,
                                color: c.accent,
                              ),
                              label: Text(
                                'Technical & Research Details →',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: 12.6,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip:
                                  'Copy hosted research URL (kilomoo.vercel.app/research)',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _copyResearchLink(context),
                              icon: Icon(
                                CupertinoIcons.link,
                                size: 15,
                                color: c.tertiaryLabel,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (!isPublic) return body;

    return Scaffold(
      body: AuroraBackground(
        child: Column(
          children: [
            PublicTopBar(
              activeTab: 'about',
              onOverview: state.openLanding,
              onAbout: () {},
              onSignIn: () => state.openAuth(register: false),
              onGetStarted: () => state.openAuth(register: true),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 21, color: tint),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14.2,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: tint),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              color: c.label,
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 14.5,
              height: 1.52,
            ),
          ),
        ],
      ),
    );
  }
}

class _SimpleStepRow extends StatelessWidget {
  const _SimpleStepRow({
    required this.step,
    required this.title,
    required this.detail,
  });

  final String step;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: c.accent,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                step,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 14.2,
                    height: 1.48,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
