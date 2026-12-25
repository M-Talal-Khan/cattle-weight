import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'landing_screen.dart';
import 'technical_monograph_screen.dart';

/// Concise In-Dashboard Reference & Portal (`Operate` / `Read` Mode).
/// Note: On the public website, all "About" material is integrated directly into
/// the unified Single-Page 3D Showcase (`LandingScreen`). Inside the signed-in
/// workspace shell, this tab gives farmers and researchers a calm quick-reference
/// card with 1-tap portals to the Full 3D Showcase and the separate Technical
/// & Research Monograph (`/research`, using a symmetric 3D depth-portal transition).
class AboutScreen extends StatelessWidget {
  const AboutScreen({
    super.key,
    this.isPublic = false,
  });

  final bool isPublic;

  void _openTechnicalMonograph3D(BuildContext context) {
    Navigator.of(context).push(
      build3DDepthPortalRoute(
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
    // Public `About` route now renders the unified Single-Page 3D Website scrolled to "Why KiloMoo"
    if (isPublic) {
      return const LandingScreen(initialSection: 1);
    }

    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final isMobile = viewportW < 600;
    final hPad = isMobile ? 16.0 : (viewportW * 0.04).clamp(24.0, 52.0);

    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, isMobile ? 22 : 36, hPad, 72),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HigPageHeader(
                  title: 'About KiloMoo',
                  subtitle:
                      'Contactless cattle weight estimation and ear-tag growth tracking — built so farms, markets, and researchers can weigh safely from a single photo.',
                  trailing: HigButton(
                    label: 'Open 3D Home Showcase',
                    icon: CupertinoIcons.cube_fill,
                    secondary: true,
                    expand: false,
                    height: isMobile ? 40 : 44,
                    onPressed: state.openLanding,
                  ),
                ),

                LayoutBuilder(
                  builder: (ctx, cns) {
                    final wide = cns.maxWidth >= 860;
                    final summary = BentoTile(
                      title: 'Three Weighing Methods, One Herd Timeline',
                      subtitle:
                          'Every animal profile accepts contactless photo estimates, built-in Schaeffer chest-tape calculations, and physical scale checkups.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _QuickNote(
                            icon: CupertinoIcons.camera_viewfinder,
                            tint: c.accent,
                            title: 'Photo + 20 cm yellow sticker (~10 sec)',
                            detail:
                                'Stand 3–5 m straight to the side in open shade. Confirm the zoomed sticker lock (or align the optional 1:1 circle across two opposite points on curved flanks).',
                          ),
                          const SizedBox(height: 12),
                          _QuickNote(
                            icon: CupertinoIcons.resize_h,
                            tint: c.amber,
                            title: 'Built-in Schaeffer chest-tape calculator',
                            detail:
                                'Measure Heart Girth and Shoulder-to-Pin Body Length in the Field Guide when a photo wall is unavailable.',
                          ),
                          const SizedBox(height: 12),
                          _QuickNote(
                            icon: CupertinoIcons.chart_bar_alt_fill,
                            tint: c.indigo,
                            title: 'Authoritative real-weight calibration',
                            detail:
                                'Whenever you log a real physical weight, daily gain (ADG) and target progress prioritize that physical measurement.',
                          ),
                        ],
                      ),
                    );

                    final researchPortal = BentoTile(
                      title: 'Muhammad Talal Khan',
                      subtitle:
                          'Creator of KiloMoo — designed the two-stage DIP sticker verification pipeline, optional 1:1 curved-flank calibration, YOLO segmentation & 9-point pose workflow, FastAPI + Modal T4 backend, and Flutter Web + Android app.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Divider(height: 1, color: c.separator),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              HigButton(
                                label: 'Technical & Research Monograph →',
                                icon: CupertinoIcons.book_fill,
                                expand: false,
                                height: 42,
                                onPressed: () =>
                                    _openTechnicalMonograph3D(context),
                              ),
                              HigButton(
                                label: 'Credits & Dataset License',
                                icon: CupertinoIcons.doc_text,
                                secondary: true,
                                expand: false,
                                height: 42,
                                onPressed: () => CreditsModal.show(context),
                              ),
                              IconButton(
                                tooltip:
                                    'Copy hosted research URL (kilomoo.vercel.app/research)',
                                onPressed: () => _copyResearchLink(context),
                                icon: Icon(
                                  CupertinoIcons.link,
                                  size: 16,
                                  color: c.secondaryLabel,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );

                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          summary,
                          const SizedBox(height: 20),
                          researchPortal,
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 6, child: summary),
                          const SizedBox(width: 22),
                          Expanded(flex: 5, child: researchPortal),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickNote extends StatelessWidget {
  const _QuickNote({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: tint),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 14.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.5,
                    height: 1.46,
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

/// Reusable Symmetric 3D Spatial Depth-Portal PageRoute (`apple-design` §7).
/// Used when diving from the Dashboard About tab into `/research` and reversing
/// symmetrically along the exact same Z-perspective trajectory on close.
PageRoute<T> build3DDepthPortalRoute<T>({
  required WidgetBuilder builder,
}) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.of(context).disableAnimations) {
        return FadeTransition(opacity: animation, child: child);
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: HigMotion.easeOut,
        reverseCurve: HigMotion.easeOut,
      );
      return AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, pageChild) {
          final t = curved.value;
          final inv = 1.0 - t;
          final s = 0.945 + 0.055 * t;
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..translateByDouble(0.0, inv * 24.0, -inv * 110.0, 1.0)
            ..rotateX(-inv * 0.055)
            ..scaleByDouble(s, s, s, 1.0);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.center,
              transform: matrix,
              child: pageChild,
            ),
          );
        },
      );
    },
  );
}
