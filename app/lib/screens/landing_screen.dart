import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/cow_scan_slider.dart';
import '../widgets/hig_widgets.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportW = MediaQuery.sizeOf(context).width;
    final horizontalPad = (viewportW * 0.045).clamp(22.0, 56.0);

    return Scaffold(
      body: AuroraBackground(
        child: Column(
          children: [
            PublicTopBar(
              activeTab: 'overview',
              onOverview: () {},
              onAbout: state.openPublicAbout,
              onSignIn: () => state.openAuth(register: false),
              onGetStarted: () => state.openAuth(register: true),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  viewportW >= 960 ? 50 : 24,
                  horizontalPad,
                  80,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // =================================================
                          // 1. FRIENDLY, SPACIOUS HERO WITH REAL BULL SLIDER
                          // =================================================
                          FadeSlideIn(
                            child: LayoutBuilder(
                              builder: (ctx, constraints) {
                                final isDesktop = constraints.maxWidth >= 960;
                                final heroCopy = _buildHeroCopy(
                                  context,
                                  c,
                                  state,
                                  isDesktop: isDesktop,
                                );
                                final heroSlider = _buildHeroSliderCard(c);

                                if (!isDesktop) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      heroCopy,
                                      const SizedBox(height: 26),
                                      heroSlider,
                                    ],
                                  );
                                }

                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(flex: 6, child: heroCopy),
                                    const SizedBox(width: 48),
                                    Expanded(flex: 6, child: heroSlider),
                                  ],
                                );
                              },
                            ),
                          ),

                          SizedBox(height: viewportW >= 960 ? 78 : 48),

                          // Calm Section Heading (no redundant kicker above heading)
                          FadeSlideIn(
                            delayMs: 60,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 680,
                              ),
                              child: Text(
                                'Everything you need to weigh and track your cattle — without heavy equipment.',
                                style: TextStyle(
                                  color: c.label,
                                  fontSize: viewportW >= 600 ? 31 : 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: viewportW >= 600 ? 32 : 22),

                          // =================================================
                          // 2. FRIENDLY ASYMMETRIC BENTO HIGHLIGHTS
                          // =================================================
                          FadeSlideIn(
                            delayMs: 100,
                            child: LayoutBuilder(
                              builder: (ctx, constraints) {
                                final isDesktop = constraints.maxWidth >= 940;
                                final isTablet = constraints.maxWidth >= 660;

                                final stepsCard = _buildThreeStepsCard(c);
                                final batchCard = _buildBatchPhotoCard(c);
                                final unitsCard = _buildUnitsCard(c);
                                final herdCard = _buildHerdGrowthCard(c);
                                final trustCard = _buildAccuracyCard(c, state);

                                if (!isTablet) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      stepsCard,
                                      const SizedBox(height: 22),
                                      batchCard,
                                      const SizedBox(height: 22),
                                      unitsCard,
                                      const SizedBox(height: 22),
                                      herdCard,
                                      const SizedBox(height: 22),
                                      trustCard,
                                    ],
                                  );
                                }

                                if (!isDesktop) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      stepsCard,
                                      const SizedBox(height: 24),
                                      IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(child: batchCard),
                                            const SizedBox(width: 24),
                                            Expanded(child: unitsCard),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      herdCard,
                                      const SizedBox(height: 24),
                                      trustCard,
                                    ],
                                  );
                                }

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(flex: 7, child: stepsCard),
                                          const SizedBox(width: 26),
                                          Expanded(
                                            flex: 5,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                batchCard,
                                                const SizedBox(height: 26),
                                                Expanded(child: unitsCard),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 26),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(flex: 5, child: herdCard),
                                          const SizedBox(width: 26),
                                          Expanded(flex: 7, child: trustCard),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 44),

                          // =================================================
                          // 3. CLEAN BOTTOM CALL-TO-ACTION BANNER
                          // =================================================
                          FadeSlideIn(
                            delayMs: 150,
                            child: BentoTile(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 36,
                                vertical: 34,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 24,
                                runSpacing: 20,
                                children: [
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 640,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Ready to try KiloMoo?',
                                          style: TextStyle(
                                            color: c.label,
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Try 50 ready-loaded cattle photos right inside the app or upload pictures from your phone or computer.',
                                          style: TextStyle(
                                            color: c.secondaryLabel,
                                            fontSize: 16,
                                            height: 1.52,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 10,
                                    children: [
                                      HigButton(
                                        label: 'About the Project',
                                        secondary: true,
                                        expand: false,
                                        onPressed: state.openPublicAbout,
                                      ),
                                      HigButton(
                                        label: 'Start Weighing Now',
                                        trailingIcon:
                                            CupertinoIcons.arrow_right,
                                        expand: false,
                                        onPressed: () =>
                                            state.openAuth(register: false),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),

                          _buildFooter(context, c, state),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCopy(
    BuildContext context,
    HigColors c,
    AppState state, {
    required bool isDesktop,
  }) {
    final headlineSize = isDesktop ? 54.0 : 35.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text(
            'Weigh Your Cattle From a Single Photo.',
            style: HigTypography.display(
              color: c.label,
              fontSize: headlineSize,
              letterSpacing: isDesktop ? -1.8 : -1.1,
              height: 1.07,
            ),
          ),
        ),
        SizedBox(height: isDesktop ? 20 : 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Text(
            'Place a flat 20 cm yellow sticker on the cow’s side, snap a photo in shade, and get a weight estimate in kg, lb, or Maunds.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: isDesktop ? 17.5 : 15.6,
              height: 1.56,
            ),
          ),
        ),
        SizedBox(height: isDesktop ? 28 : 20),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            HigButton(
              label: 'Start Weighing Now',
              trailingIcon: CupertinoIcons.arrow_right,
              expand: false,
              height: isDesktop ? 50 : 46,
              onPressed: () => state.openAuth(register: false),
            ),
            HigButton(
              label: 'Learn More',
              secondary: true,
              expand: false,
              height: isDesktop ? 50 : 46,
              onPressed: state.openPublicAbout,
            ),
          ],
        ),
        SizedBox(height: isDesktop ? 32 : 22),
        Divider(height: 1, thickness: 0.8, color: c.separator),
        SizedBox(height: isDesktop ? 20 : 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Expanded(
              child: _SimpleHeroStat(
                value: '1 Photo',
                caption: 'No scale needed',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _SimpleHeroStat(
                value: '20 cm',
                caption: 'Yellow sticker',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _SimpleHeroStat(
                value: '5 Units',
                caption: 'kg, lb, Maund',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroSliderCard(HigColors c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CowScanSlider(),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Text(
              'Drag the handle across the bull to compare the original photo and automatic body + sticker detection.',
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreeStepsCard(HigColors c) {
    return BentoTile(
      title: 'Three Easy Steps',
      subtitle:
          'A round 20 cm sticker on the animal’s flank sets real-world scale so distance from the camera never distorts the reading.',
      child: Column(
        children: const [
          _FriendlyStepRow(
            number: '1',
            title: 'Place a matte, rigid yellow round sticker',
            detail:
                'Hold or stick a stiff, non-reflective 20 cm golden-yellow circle flat against the middle of the animal’s side facing the camera.',
          ),
          SizedBox(height: 14),
          _FriendlyStepRow(
            number: '2',
            title: 'Snap in open shade against a clean contrasting wall',
            detail:
                'Keep the animal out of direct sunlight and away from night flash shadows, with zero other cattle in the background, 3–5 meters straight to the side.',
          ),
          SizedBox(height: 14),
          _FriendlyStepRow(
            number: '3',
            title: 'Confirm the sticker & see the weight',
            detail:
                'KiloMoo highlights the sticker in under a second — save custom sticker sizes for your session, tap Confirm, and get your weight estimate.',
          ),
        ],
      ),
    );
  }

  Widget _buildBatchPhotoCard(HigColors c) {
    return const BentoTile(
      title: 'Upload 10+ Photos at Once',
      subtitle:
          'Confirm each sticker in one tap while weight estimates finish in the background — even if you lock your phone.',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          MonoTag(text: 'Multi-Photo Upload'),
          MonoTag(text: 'Filter by Status'),
          MonoTag(text: 'Edit Sticker Size Live'),
        ],
      ),
    );
  }

  Widget _buildUnitsCard(HigColors c) {
    return BentoTile(
      title: 'Switch Weight Units Instantly',
      subtitle:
          'Choose your market unit in Settings — every estimate, chart, and CSV export updates automatically.',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          MonoTag(text: 'Kilograms (kg)', tint: c.accent),
          const MonoTag(text: 'Pounds (lb)'),
          const MonoTag(text: 'Maunds / Mann (40 kg)'),
          const MonoTag(text: 'Stones (st)'),
          const MonoTag(text: 'Quintals (100 kg)'),
        ],
      ),
    );
  }

  Widget _buildHerdGrowthCard(HigColors c) {
    return const BentoTile(
      title: 'Track Weight Gain by Ear Tag',
      subtitle:
          'Log photo estimates, chest-tape readings, and scale checkups together to follow daily gain and target weights.',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          MonoTag(text: 'Ear-Tag Profiles'),
          MonoTag(text: 'Growth Charts'),
          MonoTag(text: 'Optional Scale Checkups'),
        ],
      ),
    );
  }

  Widget _buildAccuracyCard(HigColors c, AppState state) {
    return BentoTile(
      title: 'Trained on 4,548 Real Cattle Photos',
      subtitle:
          'Combines body outline, 9 anatomical landmarks, and 3D chest roundness — locking onto the reference sticker 98% of the time on unseen cattle.',
      trailing: TextButton(
        onPressed: state.openPublicAbout,
        child: Text(
          'How the AI works →',
          style: TextStyle(
            color: c.accent,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.surfaceWell,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Wrap(
          spacing: 32,
          runSpacing: 14,
          children: const [
            _SimpleHeroStat(
              value: '4,548',
              caption: 'Real cattle photos studied',
            ),
            _SimpleHeroStat(
              value: '98%',
              caption: 'Automatic sticker detection',
            ),
            _SimpleHeroStat(
              value: 'Web + Android',
              caption: 'Works on laptop & phone',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context, HigColors c, AppState state) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 10,
        children: [
          Text(
            'KiloMoo  ·  Created by Muhammad Talal Khan',
            style: TextStyle(color: c.secondaryLabel, fontSize: 14),
          ),
          Wrap(
            spacing: 18,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: state.openPublicAbout,
                child: Text(
                  'About KiloMoo',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                ),
              ),
              TextButton(
                onPressed: state.openResearchMonograph,
                child: Text(
                  'Technical & Research Details',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                ),
              ),
              TextButton.icon(
                onPressed: () => CreditsModal.show(context),
                icon: Icon(
                  CupertinoIcons.doc_text,
                  size: 15,
                  color: c.secondaryLabel,
                ),
                label: Text(
                  'Credits & Dataset License',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimpleHeroStat extends StatelessWidget {
  const _SimpleHeroStat({
    required this.value,
    required this.caption,
  });

  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: c.label,
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: c.secondaryLabel,
            fontSize: isMobile ? 12.2 : 13.4,
          ),
        ),
      ],
    );
  }
}

class _FriendlyStepRow extends StatelessWidget {
  const _FriendlyStepRow({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.accent,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: c.label,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 14.5,
                    height: 1.5,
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

/// Shared Top Bar for Public Overview & Public About screens.
class PublicTopBar extends StatelessWidget {
  const PublicTopBar({
    super.key,
    required this.activeTab,
    required this.onOverview,
    required this.onAbout,
    required this.onSignIn,
    required this.onGetStarted,
  });

  final String activeTab;
  final VoidCallback onOverview;
  final VoidCallback onAbout;
  final VoidCallback onSignIn;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final viewportW = MediaQuery.sizeOf(context).width;
    final compact = viewportW < 680;
    final horizontalPad = (viewportW * 0.045).clamp(18.0, 56.0);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: c.cardSolid.withValues(alpha: 0.90),
            border: Border(bottom: BorderSide(color: c.separator)),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 14 : horizontalPad,
                    vertical: compact ? 10 : 14,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onOverview,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: AppLogo(
                            size: compact ? 32 : 38,
                            showWordmark: !compact || viewportW >= 355,
                          ),
                        ),
                      ),
                      const Spacer(),
                      _NavTabLink(
                        label: 'Home',
                        active: activeTab == 'overview',
                        onTap: onOverview,
                      ),
                      SizedBox(width: compact ? 2 : 6),
                      _NavTabLink(
                        label: 'About',
                        active: activeTab == 'about',
                        onTap: onAbout,
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 6),
                        _NavTabLink(
                          label: 'Credits',
                          active: false,
                          onTap: () => CreditsModal.show(context),
                        ),
                        const SizedBox(width: 12),
                        Container(width: 1, height: 20, color: c.separator),
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: onSignIn,
                          child: Text(
                            'Sign In',
                            style: TextStyle(
                              color: c.label,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(width: compact ? 6 : 10),
                      HigButton(
                        label: compact ? 'Sign In' : 'Get Started',
                        expand: false,
                        height: compact ? 36 : 40,
                        onPressed: compact ? onSignIn : onGetStarted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabLink extends StatelessWidget {
  const _NavTabLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: active ? c.label : c.secondaryLabel,
              fontSize: 15,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: active ? 18 : 0,
            height: 2,
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}
