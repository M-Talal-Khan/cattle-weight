import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'landing_screen.dart';
import 'technical_monograph_screen.dart';

/// Distinct editorial About page focused on WHY KiloMoo exists, WHO it helps,
/// and the story behind its calibration approach — zero duplication with Home's
/// interactive demo/steps and zero redundant Weigh/Sticker buttons inside the app shell.
class AboutScreen extends StatelessWidget {
  const AboutScreen({
    super.key,
    this.isPublic = false,
  });

  final bool isPublic;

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
    final isDesktop = viewportW >= 920;
    final hPad = isMobile ? 16.0 : (viewportW * 0.04).clamp(24.0, 52.0);

    final body = ListView(
      padding: EdgeInsets.fromLTRB(
        hPad,
        isMobile ? 22 : 36,
        hPad,
        72,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Clean Header — Get Started only when public (zero redundant dashboard buttons)
                HigPageHeader(
                  title: 'About KiloMoo',
                  subtitle:
                      'A calm, low-cost alternative to heavy cattle weighbridges — built so farms, livestock markets, and researchers can weigh animals safely from a single photo.',
                  trailing: isPublic
                      ? HigButton(
                          label: state.isAuthenticated
                              ? 'Back to Dashboard'
                              : 'Get Started Free',
                          icon: state.isAuthenticated
                              ? CupertinoIcons.square_grid_2x2_fill
                              : null,
                          trailingIcon: state.isAuthenticated
                              ? null
                              : CupertinoIcons.arrow_right,
                          expand: false,
                          height: isMobile ? 42 : 46,
                          onPressed: state.isAuthenticated
                              ? state.openDashboard
                              : () => state.openAuth(register: true),
                        )
                      : null,
                ),

                // 2. Editorial Split: Why It Matters + Key Impact Numbers
                LayoutBuilder(
                  builder: (ctx, cns) {
                    final wide = cns.maxWidth >= 860;
                    final story = BentoTile(
                      title: 'Why Weighing Cattle Is Hard on Most Farms',
                      subtitle:
                          'Weight drives fair pricing, feed planning, and medicine dosing — yet most farms still have to guess by eye.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ProblemRow(
                            icon: CupertinoIcons.money_dollar_circle,
                            tint: c.amber,
                            title: 'Weighbridges cost thousands',
                            detail:
                                'Steel scales require flat concrete foundations and cannot travel to open pastures or seasonal cattle markets.',
                          ),
                          const SizedBox(height: 14),
                          _ProblemRow(
                            icon: CupertinoIcons.heart_slash,
                            tint: c.red,
                            title: 'Metal chutes stress and injure animals',
                            detail:
                                'Forcing heavy bulls or pregnant cows onto narrow steel ramps leads to panic, slipping, bruising, and handler risk.',
                          ),
                          const SizedBox(height: 14),
                          _ProblemRow(
                            icon: CupertinoIcons.stopwatch,
                            tint: c.indigo,
                            title: 'Chest tapes require physical restraint',
                            detail:
                                'Wrapping a tape around a restless animal is slow and risky for regular herd growth checkups.',
                          ),
                        ],
                      ),
                    );

                    final whoCard = BentoTile(
                      title: 'Who KiloMoo Is Built For',
                      subtitle:
                          'Practical tools for everyday livestock work and academic evaluation.',
                      child: Column(
                        children: [
                          _AudienceItem(
                            icon: CupertinoIcons.house_fill,
                            tint: c.accent,
                            title: 'Dairy & beef farms',
                            detail:
                                'Catch slow weight gain early and monitor average daily gain by ear tag.',
                          ),
                          const SizedBox(height: 12),
                          _AudienceItem(
                            icon: CupertinoIcons.cart_fill,
                            tint: c.cyan,
                            title: 'Market buyers & traders',
                            detail:
                                'Check estimates in kg, Maunds (40 kg), lb, or Quintals before agreeing a price.',
                          ),
                          const SizedBox(height: 12),
                          _AudienceItem(
                            icon: CupertinoIcons.bandage_fill,
                            tint: c.amber,
                            title: 'Vets & feed advisors',
                            detail:
                                'Reduce dewormer and antibiotic under-dosing or waste without restraining every head.',
                          ),
                          const SizedBox(height: 12),
                          _AudienceItem(
                            icon: CupertinoIcons.book_fill,
                            tint: c.indigo,
                            title: 'Students & researchers',
                            detail:
                                'Open pipeline, verified calibration workflow, and CSV export ready for analysis.',
                          ),
                        ],
                      ),
                    );

                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          story,
                          const SizedBox(height: 20),
                          whoCard,
                        ],
                      );
                    }

                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 7, child: story),
                          const SizedBox(width: 24),
                          Expanded(flex: 5, child: whoCard),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // 3. Three Ways to Weigh Comparison (Lives ONLY on About — zero Home duplication)
                BentoTile(
                  title: 'Three Ways to Weigh in One Tracker',
                  subtitle:
                      'Log contactless photo estimates alongside chest-tape readings or physical scale checkups under one animal profile.',
                  child: Column(
                    children: [
                      _ComparisonRow(
                        method: 'KiloMoo Photo Scale',
                        gear: 'Phone + 20 cm yellow sticker',
                        stress: 'None (stand 3–5 m away)',
                        speed: '~10 sec / head',
                        highlight: true,
                        isDesktop: isDesktop,
                      ),
                      const SizedBox(height: 10),
                      _ComparisonRow(
                        method: 'Schaeffer Chest Tape (built in)',
                        gear: 'Cloth measuring tape',
                        stress: 'Moderate (restraint needed)',
                        speed: '1–2 min / head',
                        highlight: false,
                        isDesktop: isDesktop,
                      ),
                      const SizedBox(height: 10),
                      _ComparisonRow(
                        method: 'Steel Walk-On Weighbridge',
                        gear: 'Concrete + heavy steel chute',
                        stress: 'High (slip & injury risk)',
                        speed: '3–5 min / head',
                        highlight: false,
                        isDesktop: isDesktop,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 4. Original Engineering Ideas + Creator & Research Monograph Link
                LayoutBuilder(
                  builder: (ctx, cns) {
                    final wide = cns.maxWidth >= 860;

                    final innovations = BentoTile(
                      title: 'What Makes KiloMoo’s Calibration Different',
                      subtitle:
                          'Two practical improvements over standard single-shot cattle weight pipelines.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ProblemRow(
                            icon: CupertinoIcons.checkmark_shield_fill,
                            tint: c.accent,
                            title: 'Two-stage sticker selection & check',
                            detail:
                                'Shows a zoomed sticker preview before running 3D depth estimation so bad detections never silently ruin a weight reading.',
                          ),
                          const SizedBox(height: 14),
                          _ProblemRow(
                            icon: CupertinoIcons.smallcircle_circle,
                            tint: c.amber,
                            title: 'Optional true-circle hand adjustment',
                            detail:
                                'When a sticker bends on a curved flank, you can optionally align a 1:1 translucent circle touching at minimum two opposite points.',
                          ),
                        ],
                      ),
                    );

                    final author = BentoTile(
                      title: 'Muhammad Talal Khan',
                      subtitle:
                          'Creator of KiloMoo — designed and built the DIP sticker pipeline, YOLO segmentation & pose training workflow, FastAPI backend, and Flutter Web + Android app.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Divider(height: 1, color: c.separator),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: c.surfaceWell,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                                onPressed: () =>
                                    _openTechnicalMonograph(context),
                                icon: Icon(
                                  CupertinoIcons.book,
                                  size: 14,
                                  color: c.accent,
                                ),
                                label: Text(
                                  'Technical & Research Details →',
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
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
                    );

                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          innovations,
                          const SizedBox(height: 20),
                          author,
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 6, child: innovations),
                          const SizedBox(width: 24),
                          Expanded(flex: 6, child: author),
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

class _ProblemRow extends StatelessWidget {
  const _ProblemRow({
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: c.surfaceWell,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tint),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.8,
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

class _AudienceItem extends StatelessWidget {
  const _AudienceItem({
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: tint),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: c.label,
                  fontSize: 14.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 13.4,
                  height: 1.42,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.method,
    required this.gear,
    required this.stress,
    required this.speed,
    required this.highlight,
    required this.isDesktop,
  });

  final String method;
  final String gear;
  final String stress;
  final String speed;
  final bool highlight;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: highlight ? c.accentSubtle : c.surfaceWell,
        borderRadius: BorderRadius.circular(13),
      ),
      child: isDesktop
          ? Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    method,
                    style: TextStyle(
                      color: highlight ? c.accent : c.label,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    gear,
                    style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    stress,
                    style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    speed,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: highlight ? c.accent : c.label,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  method,
                  style: TextStyle(
                    color: highlight ? c.accent : c.label,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$gear  ·  $speed',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.5),
                ),
                Text(
                  'Animal stress: $stress',
                  style: TextStyle(color: c.tertiaryLabel, fontSize: 12.8),
                ),
              ],
            ),
    );
  }
}
