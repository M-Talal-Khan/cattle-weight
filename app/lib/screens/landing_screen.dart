import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../utils/apk_downloader.dart';
import '../widgets/app_logo.dart';
import '../widgets/cattle_3d_stage.dart' deferred as stage3d;
import '../widgets/cow_scan_slider.dart';
import '../widgets/deferred_loader.dart';
import '../widgets/hig_widgets.dart';

/// Unified Single-Page 3D Website (`design kar` + Antigravity architectural opening).
/// - **First Load (`100dvh` Opening Fold):** Pure, plain, classy display typography
///   and two minimal actions floating over a clean cloud-aurora hue — zero boxes
///   or clutter on first load, just like Google Antigravity.
/// - **Below the Opening Fold:** 4-legged 3D Cattle Stage (`3D Mesh` | `3D Dots` | `Photo Split`)
///   with 9 on-body connected landmarks, merged "Why KiloMoo" farm story, HCI-clickable
///   4-step 3D vision stack, interactive 3D bent-sticker simulator, 3-way method
///   comparison + live unit switcher, real 226 kg cow proof, and 3D Research Portal.
/// - **Always-Visible 3D Zig-Zag Scroll Track:** Dedicated unobscured right-margin
///   3D measuring-tape & bull-contour track (never covered by cards).
/// - **Signed-In Return:** Dedicated `FloatingBackToDashboardPill` pinned cleanly
///   at bottom-right without mutating the Home page's own buttons.
class LandingScreen extends StatefulWidget {
  const LandingScreen({
    super.key,
    this.enable3DStage = true,
    this.initialSection = 0,
  });

  final bool enable3DStage;
  final int initialSection;

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _stage3DKey = GlobalKey();
  late final List<GlobalKey> _sectionKeys = List.generate(
    _sectionLabels.length,
    (_) => GlobalKey(),
  );

  static const List<String> _sectionLabels = [
    'Overview',
    '3D Model',
    'Why KiloMoo',
    '3D Pipeline',
    'Calibration',
    'Methods & Units',
    'Research',
  ];

  int _activeStep = 0;
  int? _openFaqIndex = 0;
  WeightUnit _previewUnit = WeightUnit.kg;
  static const double _sampleBullKg = 412.0;

  // Stabilizes mobile hero height against Chrome Mobile URL-bar hide/show jitter
  // during vertical scrolling (`100svh` equivalent — only updates on real width/orientation change).
  double _lockedMobileViewportW = -1.0;
  double _lockedMobileHeroHeight = 560.0;

  static const _faqs = [
    (
      q: 'Does camera distance affect the weight estimate?',
      a: 'No. Because the flat 20 cm yellow sticker has a known physical size, KiloMoo calculates exact pixels-per-centimeter for each photo before measuring body length, girth, and 3D shape.',
    ),
    (
      q: 'What if the sticker sits on a curved side or gets missed?',
      a: 'KiloMoo shows a live zoomed preview before estimating weight. Keep the automatic sub-pixel lock whenever it looks close (casual hand tweaks can skew 3D weight). Only if the ring is obviously too small, too large, or severely curved, zoom in up to 14× to align a 1:1 circle across two opposite points.',
    ),
    (
      q: 'Can I keep using my phone while photos are processed?',
      a: 'Yes. Upload multiple photos, confirm each yellow sticker, and lock your phone or switch apps — background jobs finish on the server and sync back automatically.',
    ),
    (
      q: 'Does it work without a steel cattle scale?',
      a: 'Yes. Besides photo estimates, KiloMoo includes a built-in Schaeffer tape-measure calculator inside the Field Guide and lets you log real scale weights anytime to track true daily gain.',
    ),
  ];

  static const _classicSteps = [
    (
      tab: '1. Sticker',
      title: 'Stick a flat 20 cm yellow circle on the animal’s flank',
      body:
          'Use a matte, rigid golden-yellow round sticker held flat against the middle of the animal’s side facing the camera. It sets real-world scale so camera distance never distorts the weight reading.',
      icon: CupertinoIcons.smallcircle_circle,
    ),
    (
      tab: '2. Photo',
      title: 'Take one straight side photo 3–5 meters away',
      body:
          'Stand level with the animal’s mid-body in open shade against a clean contrasting wall. Make sure the full back, chest, belly, and legs fit inside the frame with no other cattle behind.',
      icon: CupertinoIcons.camera_viewfinder,
    ),
    (
      tab: '3. Confirm',
      title: 'Verify the sticker ring — results finish in the background',
      body:
          'KiloMoo detects the yellow circle in under a second so you can tap Confirm (or nudge the translucent 1:1 circle by hand for curved flanks). Heavy 3D weight estimates keep running even if you lock your phone.',
      icon: CupertinoIcons.checkmark_seal_fill,
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSection > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Section 1 in legacy routes maps to 'Why KiloMoo' (index 2)
        final target = widget.initialSection == 1 ? 2 : widget.initialSection;
        _scrollToSection(target);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(int index) {
    if (index < 0 || index >= _sectionKeys.length) return;
    if (index == 0 && _scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 360),
        curve: HigMotion.easeOut,
      );
      return;
    }
    final ctx = _sectionKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: HigMotion.easeOut,
        alignment: 0.08,
      );
    }
  }

  Widget _wrapTilt(Widget child, {double radius = 18, double maxDeg = 2.8}) {
    // Skip fine-pointer 3D perspective Matrix4 layers completely on touch/mobile viewports (< 920 px)
    // so mobile cards composite as flat cached GPU tiles with zero non-affine Matrix4 cost.
    if (!widget.enable3DStage || MediaQuery.sizeOf(context).width < 920) {
      return child;
    }
    return Tilt3DCard(
      borderRadius: radius,
      maxTiltDeg: maxDeg,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final viewportSize = MediaQuery.sizeOf(context);
    final viewportW = viewportSize.width;
    final viewportH = viewportSize.height;
    final isDesktop = viewportW >= 920;
    final hasRight3DTrack = viewportW >= 1040 && widget.enable3DStage;
    final hPad = (viewportW * 0.04).clamp(16.0, 56.0);
    final authed = state.isAuthenticated;

    // Opening viewport height: fills 100% of the initial screen with pure, classy
    // Antigravity-style typography & calm space so no dark media box intrudes on load!
    // On mobile, lock height per orientation (`100svh` rule) so Chrome Mobile's
    // collapsing address bar never triggers a 64px full-page layout jump mid-scroll.
    final rawHeroHeight = (viewportH - (isDesktop ? 104.0 : 90.0)).clamp(
      480.0,
      920.0,
    );
    if (!isDesktop && (viewportW - _lockedMobileViewportW).abs() > 24.0) {
      _lockedMobileViewportW = viewportW;
      _lockedMobileHeroHeight = rawHeroHeight;
    }
    final openingHeroHeight = isDesktop
        ? rawHeroHeight
        : _lockedMobileHeroHeight;

    return Scaffold(
      body: AuroraBackground(
        scrollController: _scrollController,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Main Single-Page Scroll (Reserves right lane on desktop so cards NEVER cover the 3D scroll track!)
            SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                hPad,
                isDesktop ? 76 : 68,
                hasRight3DTrack ? hPad + 68 : hPad,
                authed ? 96 : 68,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // =====================================================
                      // SECTION 0 — ANTIGRAVITY PLAIN-TEXT OPENING VIEWPORT
                      // (100% plain, clean, classy typography & space on load!)
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[0],
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: openingHeroHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 24),

                              // Centerpiece Architectural Typography Block
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ChoreographedEntrance(
                                    delayMs: 0,
                                    durationMs: 420,
                                    offsetY: 14,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 960,
                                      ),
                                      child: Text(
                                        'Weigh Your Cattle\nFrom a Single Photo.',
                                        textAlign: TextAlign.center,
                                        style: HigTypography.display(
                                          color: c.label,
                                          fontSize: isDesktop ? 66 : 38,
                                          letterSpacing: isDesktop
                                              ? -2.4
                                              : -1.25,
                                          height: 1.04,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ChoreographedEntrance(
                                    delayMs: 70,
                                    durationMs: 400,
                                    offsetY: 9,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 570,
                                      ),
                                      child: Text(
                                        'Place a flat 20 cm yellow circle on the animal’s flank, take one side photo in shade, and read 3D-calibrated weight in kg, lb, or Maunds.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: c.secondaryLabel,
                                          fontSize: isDesktop ? 18.2 : 15.6,
                                          height: 1.56,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                  ChoreographedEntrance(
                                    delayMs: 120,
                                    durationMs: 380,
                                    offsetY: 8,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 12,
                                      runSpacing: 10,
                                      children: [
                                        HigButton(
                                          label: 'Start Weighing Now',
                                          trailingIcon:
                                              CupertinoIcons.arrow_right,
                                          expand: false,
                                          height: 48,
                                          onPressed: authed
                                              ? state.openDashboard
                                              : () => state.openAuth(
                                                  register: false,
                                                ),
                                        ),
                                        HigButton(
                                          label: 'Explore 3D Model',
                                          secondary: true,
                                          trailingIcon:
                                              CupertinoIcons.arrow_down,
                                          expand: false,
                                          height: 48,
                                          onPressed: () => _scrollToSection(1),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              // Whisper-Quiet Minimal Scroll Cue at Foot of First Viewport
                              Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: GestureDetector(
                                  onTap: () => _scrollToSection(1),
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Scroll to inspect 3D anatomy',
                                          style: TextStyle(
                                            color: c.tertiaryLabel,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: -0.1,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          CupertinoIcons.chevron_down,
                                          size: 13,
                                          color: c.tertiaryLabel,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      ),

                      SizedBox(height: isDesktop ? 36 : 24),

                      // =====================================================
                      // SECTION 1 — INTERACTIVE 4-LEGGED 3D CATTLE STAGE
                      // (3D Mesh | 3D Dots | Photo Split + 9 Connected Points)
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[1],
                        child: Column(
                          key: _stage3DKey,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Interactive 3D Cattle Anatomy & Scale Lock',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: c.label,
                                fontSize: isDesktop ? 31 : 23,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: Text(
                                'Switch between the full 360° 3D bull mesh, the uniform 1,468-point 3D cloud, and the original photo split — or toggle the connected 9-point skeletal rig.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: c.secondaryLabel,
                                  fontSize: 15.2,
                                  height: 1.52,
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isDesktop ? 860 : 960,
                              ),
                              child: widget.enable3DStage
                                  ? DeferredLoader(
                                      loadLibrary: stage3d.loadLibrary,
                                      builder: () => stage3d.Cattle3DHeroStage(
                                        pageScrollController: _scrollController,
                                      ),
                                      placeholder: const AspectRatio(
                                        aspectRatio: 4.0 / 3.0,
                                        child: Center(
                                          child: CupertinoActivityIndicator(),
                                        ),
                                      ),
                                    )
                                  : _buildClassic2DSliderCard(
                                      c,
                                      isDesktop: isDesktop,
                                    ),
                            ),
                          ],
                        ),
                      ),
                      ),

                      SizedBox(height: isDesktop ? 88 : 56),

                      // =====================================================
                      // SECTION 2 — WHY WEIGHING CATTLE IS HARD + WHO IT HELPS
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[2],
                          child: _buildWhyAndAudienceSection(
                            c,
                            isDesktop: isDesktop,
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? 88 : 56),

                      // =====================================================
                      // SECTION 3 — HCI-CLICKABLE 4-STEP 3D VISION STACK
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[3],
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1180),
                              child: widget.enable3DStage
                                  ? DeferredLoader(
                                      loadLibrary: stage3d.loadLibrary,
                                      builder: () =>
                                          stage3d.Pipeline3DLayerStack(),
                                    )
                                  : _buildClassic3StepSwitcher(
                                      c,
                                      isDesktop: isDesktop,
                                    ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? 88 : 56),

                      // =====================================================
                      // SECTION 4 — ORIGINAL CALIBRATION + 3D BENT-STICKER SIM
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[4],
                          child: _buildCalibrationInnovationsSection(
                            c,
                            isDesktop: isDesktop,
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? 88 : 56),

                      // =====================================================
                      // SECTION 5 — THREE WAYS TO WEIGH + UNITS + FIELD PROOF
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[5],
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildMethodsAndUnitsSection(
                                c,
                                isDesktop: isDesktop,
                              ),
                              SizedBox(height: isDesktop ? 76 : 52),
                              _wrapTilt(
                                _buildAnatomicalShowcase(
                                  c,
                                  state,
                                  isDesktop: isDesktop,
                                ),
                                radius: 18,
                                maxDeg: 2.0,
                              ),
                              SizedBox(height: isDesktop ? 68 : 46),
                              _buildPhotoTipsStrip(c, isDesktop: isDesktop),
                              SizedBox(height: isDesktop ? 68 : 46),
                              _buildFaqSection(c, isDesktop: isDesktop),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? 88 : 56),

                      // =====================================================
                      // SECTION 6 — 3D TECHNICAL RESEARCH PORTAL + FINAL CTA
                      // =====================================================
                      RepaintBoundary(
                        child: KeyedSubtree(
                          key: _sectionKeys[6],
                          child: _buildResearchPortalAndCta(
                            context,
                            c,
                            state,
                            isDesktop: isDesktop,
                            authed: authed,
                          ),
                        ),
                      ),

                      const SizedBox(height: 36),

                      RepaintBoundary(child: _buildFooter(context, c, state)),
                    ],
                  ),
                ),
              ),
            ),

            // 2. ALWAYS-VISIBLE 3D ZIG-ZAG CATTLE SCROLL-PROGRESS TRACK (IN FRONT OF CARDS!)
            if (widget.enable3DStage)
              DeferredLoader(
                loadLibrary: stage3d.loadLibrary,
                builder: () => stage3d.CattleScrollDepthOverlay(
                  scrollController: _scrollController,
                  sectionTitles: _sectionLabels,
                  onJumpToSection: _scrollToSection,
                ),
                placeholder: const SizedBox.shrink(),
              ),

            // 3. FLOATING MINIMAL GLASS NAVBAR + EMBEDDED MOBILE SCROLL PROGRESS PILL
            // (Column guarantees the progress bar NEVER overlaps or hides under the navbar!)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 24 : 12,
                    vertical: isDesktop ? 14 : 10,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1280),
                          child: PublicTopBar(
                            activeTab: 'overview',
                            floatingPill: true,
                            onOverview: () => _scrollToSection(0),
                            onModel3D: () => _scrollToSection(1),
                            onAbout: () => _scrollToSection(2),
                            onPipeline: () => _scrollToSection(3),
                            onResearch: state.openResearchMonograph,
                            onSignIn: () => state.openAuth(register: false),
                            onGetStarted: () => state.openAuth(register: true),
                          ),
                        ),
                      ),
                      if (widget.enable3DStage && !hasRight3DTrack) ...[
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: DeferredLoader(
                            loadLibrary: stage3d.loadLibrary,
                            builder: () => stage3d.CattleScrollProgressPill(
                              scrollController: _scrollController,
                            ),
                            placeholder: const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // 4. DEDICATED FLOATING BOTTOM-RIGHT "BACK TO DASHBOARD" PILL WHEN SIGNED IN
            if (authed)
              FloatingBackToDashboardPill(onPressed: state.openDashboard),
          ],
        ),
      ),
    );
  }

  Widget _buildWhyAndAudienceSection(
    HigColors c, {
    required bool isDesktop,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Why Weighing Cattle Is Hard on Most Farms',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 31 : 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Text(
              'Live weight drives fair market pricing, feed rations, and medicine dosing — yet steel scales stay out of reach for everyday pasture and market work.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 15.2,
                height: 1.54,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 880;

            final problemsCard = _wrapTilt(
              Container(
                padding: EdgeInsets.all(isDesktop ? 26 : 20),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: c.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What blocks regular weigh-ins',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ProblemPoint(
                      icon: CupertinoIcons.money_dollar_circle,
                      tint: c.amber,
                      title: 'Steel weighbridges cost thousands',
                      detail:
                          'Walk-on scales need flat concrete foundations and cannot travel to open pastures or seasonal cattle markets.',
                    ),
                    const SizedBox(height: 12),
                    _ProblemPoint(
                      icon: CupertinoIcons.heart_slash,
                      tint: c.red,
                      title: 'Metal chutes stress and bruise animals',
                      detail:
                          'Forcing heavy bulls or pregnant cows onto narrow steel ramps causes panic, slipping, weight shrink, and handler injury risk.',
                    ),
                    const SizedBox(height: 12),
                    _ProblemPoint(
                      icon: CupertinoIcons.stopwatch,
                      tint: c.indigo,
                      title: 'Chest tapes require physical restraint',
                      detail:
                          'Wrapping a cloth tape around a restless animal takes minutes per head and slows routine herd checkups.',
                    ),
                  ],
                ),
              ),
              radius: 18,
              maxDeg: 2.4,
            );

            final audienceCard = _wrapTilt(
              Container(
                padding: EdgeInsets.all(isDesktop ? 26 : 20),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: c.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Who KiloMoo is built for',
                      style: TextStyle(
                        color: c.label,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _AudienceRow(
                      icon: CupertinoIcons.house_fill,
                      tint: c.accent,
                      title: 'Dairy & beef farms',
                      detail:
                          'Spot stalled growth early and track average daily gain by ear tag.',
                    ),
                    const SizedBox(height: 14),
                    _AudienceRow(
                      icon: CupertinoIcons.cart_fill,
                      tint: c.cyan,
                      title: 'Market buyers & traders',
                      detail:
                          'Check weight in kg, Maunds (40 kg), lb, or Quintals before agreeing a price.',
                    ),
                    const SizedBox(height: 14),
                    _AudienceRow(
                      icon: CupertinoIcons.bandage_fill,
                      tint: c.amber,
                      title: 'Vets & feed advisors',
                      detail:
                          'Dose dewormers and antibiotics accurately without restraining every animal.',
                    ),
                    const SizedBox(height: 14),
                    _AudienceRow(
                      icon: CupertinoIcons.book_fill,
                      tint: c.indigo,
                      title: 'Students & researchers',
                      detail:
                          'Inspect every DIP/ML stage, export herd CSVs, or attach your own free Modal GPU.',
                    ),
                  ],
                ),
              ),
              radius: 18,
              maxDeg: 2.4,
            );

            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  problemsCard,
                  const SizedBox(height: 18),
                  audienceCard,
                ],
              );
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 6, child: problemsCard),
                  const SizedBox(width: 22),
                  Expanded(flex: 5, child: audienceCard),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCalibrationInnovationsSection(
    HigColors c, {
    required bool isDesktop,
  }) {
    final leftStory = _wrapTilt(
      Container(
        padding: EdgeInsets.all(isDesktop ? 26 : 20),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: c.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What Makes KiloMoo’s Calibration Different',
              style: TextStyle(
                color: c.label,
                fontSize: isDesktop ? 24 : 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Because 3D volume scales with the cube of pixel-to-centimeter ratio, tiny sticker errors ruin single-shot pipelines. KiloMoo adds two practical safeguards:',
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 14.8,
                height: 1.54,
              ),
            ),
            const SizedBox(height: 18),
            _ProblemPoint(
              icon: CupertinoIcons.checkmark_shield_fill,
              tint: c.accent,
              title: 'Two-stage sticker preview before 3D inference',
              detail:
                  'Displays a zoomed circular lock in under a second so bad detections never silently corrupt a 3D weight run.',
            ),
            const SizedBox(height: 12),
            _ProblemPoint(
              icon: CupertinoIcons.smallcircle_circle,
              tint: c.amber,
              title: 'Optional 1:1 true-circle hand calibration',
              detail:
                  'If a sticker bends on a curved ribcage, align the translucent 1:1 circle so it touches at minimum two opposite points to recover the true un-foreshortened diameter.',
            ),
          ],
        ),
      ),
      radius: 18,
      maxDeg: 2.3,
    );

    final rightSim = _wrapTilt(
      DeferredLoader(
        loadLibrary: stage3d.loadLibrary,
        builder: () => stage3d.CurvedSticker3DDemo(),
      ),
      radius: 18,
      maxDeg: 2.3,
    );

    return LayoutBuilder(
      builder: (ctx, cns) {
        if (cns.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              leftStory,
              const SizedBox(height: 18),
              rightSim,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 6, child: leftStory),
              const SizedBox(width: 22),
              Expanded(flex: 6, child: rightSim),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMethodsAndUnitsSection(
    HigColors c, {
    required bool isDesktop,
  }) {
    final comparisonCard = _wrapTilt(
      Container(
        padding: EdgeInsets.all(isDesktop ? 26 : 20),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: c.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Three Ways to Weigh in One Tracker',
              style: TextStyle(
                color: c.label,
                fontSize: isDesktop ? 24 : 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Combine contactless photo estimates, cloth chest-tape measurements, and physical scale checkups under a single ear-tag timeline.',
              style: TextStyle(
                color: c.secondaryLabel,
                fontSize: 14.8,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            _MethodCompareRow(
              method: 'KiloMoo Photo Scale',
              gear: 'Phone + 20 cm yellow sticker',
              stress: 'Zero stress (3–5 m away)',
              speed: '~10 sec / head',
              highlight: true,
              isDesktop: isDesktop,
            ),
            const SizedBox(height: 10),
            _MethodCompareRow(
              method: 'Schaeffer Chest Tape (built in)',
              gear: 'Cloth measuring tape',
              stress: 'Moderate (restraint needed)',
              speed: '1–2 min / head',
              highlight: false,
              isDesktop: isDesktop,
            ),
            const SizedBox(height: 10),
            _MethodCompareRow(
              method: 'Steel Walk-On Weighbridge',
              gear: 'Concrete + heavy steel chute',
              stress: 'High (slip & bruising risk)',
              speed: '3–5 min / head',
              highlight: false,
              isDesktop: isDesktop,
            ),
          ],
        ),
      ),
      radius: 18,
      maxDeg: 2.0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        comparisonCard,
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (ctx, cns) {
            final wide = cns.maxWidth >= 880;
            final converter = _wrapTilt(
              _buildLiveUnitCard(c),
              radius: 18,
              maxDeg: 2.6,
            );
            final grid = _buildFeatureGrid(c, twoCol: wide);

            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  converter,
                  const SizedBox(height: 18),
                  grid,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 5, child: converter),
                  const SizedBox(width: 22),
                  Expanded(flex: 7, child: grid),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLiveUnitCard(HigColors c) {
    final converted = _previewUnit.fromKg(_sampleBullKg);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Read weight in local market units',
                style: TextStyle(
                  color: c.label,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.35,
                ),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: converted),
                  duration: const Duration(milliseconds: 220),
                  curve: HigMotion.easeOut,
                  builder: (context, val, _) {
                    return Text(
                      '${val.toStringAsFixed(_previewUnit.decimals)} ${_previewUnit.symbol}',
                      style: TextStyle(
                        color: c.accent,
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sample bull reading converted live. Switch units anytime in Settings and every herd chart updates automatically.',
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 14.2,
                  height: 1.52,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: WeightUnit.values.map((u) {
              return AppleGlassCapsule(
                label: u.symbol,
                active: u == _previewUnit,
                compact: true,
                onTap: () => setState(() => _previewUnit = u),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid(HigColors c, {required bool twoCol}) {
    const features = [
      (
        icon: CupertinoIcons.layers_alt_fill,
        title: 'Batch photo queue',
        body:
            'Upload 10+ cattle photos together and let background jobs finish even if your phone locks.',
      ),
      (
        icon: CupertinoIcons.graph_circle_fill,
        title: 'Ear-tag growth charts',
        body:
            'Track photo estimates, tape readings, and physical scale weights with average daily gain.',
      ),
      (
        icon: CupertinoIcons.arrow_up_arrow_down_circle_fill,
        title: 'Priority queue preemption',
        body:
            'Reorder waiting cattle or jump an urgent animal to #1 Next during market rush hours.',
      ),
      (
        icon: CupertinoIcons.cloud_fill,
        title: 'Bring your own free GPU',
        body:
            'Attach a private serverless Modal T4 GPU with one script and pair web or Android via link.',
      ),
    ];

    if (!twoCol) {
      return Column(
        children: [
          for (var i = 0; i < features.length; i++) ...[
            _wrapTilt(_miniFeatureTile(c, features[i]), radius: 18),
            if (i < features.length - 1) const SizedBox(height: 14),
          ],
        ],
      );
    }
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _wrapTilt(_miniFeatureTile(c, features[0]), radius: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _wrapTilt(_miniFeatureTile(c, features[1]), radius: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _wrapTilt(_miniFeatureTile(c, features[2]), radius: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _wrapTilt(_miniFeatureTile(c, features[3]), radius: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniFeatureTile(
    HigColors c,
    ({IconData icon, String title, String body}) f,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(f.icon, size: 21, color: c.accent),
          const SizedBox(height: 10),
          Text(
            f.title,
            style: TextStyle(
              color: c.label,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            f.body,
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 13.8,
              height: 1.48,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnatomicalShowcase(
    HigColors c,
    AppState state, {
    required bool isDesktop,
  }) {
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Image.asset(
          'assets/guide/tape_measure_real.jpg',
          fit: BoxFit.cover,
        ),
      ),
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Built on real body geometry — not guesswork',
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 28 : 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1.18,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Here is an unseen 226 kg dataset cow annotated directly by our trained YOLOv8s-seg contour mask, 0.992 circularity sticker detector, and 9-point YOLOv8s-pose anatomical tracker. Those exact landmarks also drive our built-in Schaeffer chest-tape calculator.',
          style: TextStyle(
            color: c.secondaryLabel,
            fontSize: 15,
            height: 1.56,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _PlainFeatureChip(label: 'Heart girth loop', colors: c),
            _PlainFeatureChip(label: 'Shoulder to pin length', colors: c),
            _PlainFeatureChip(label: '99.2% sticker circularity', colors: c),
          ],
        ),
        const SizedBox(height: 20),
        HigButton(
          label: 'Inspect Pipeline Architecture',
          secondary: true,
          trailingIcon: CupertinoIcons.arrow_right,
          expand: false,
          height: 44,
          onPressed: state.openResearchMonograph,
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isDesktop ? 26 : 18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: c.cardShadow,
      ),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: photo),
                const SizedBox(width: 32),
                Expanded(flex: 5, child: copy),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                photo,
                const SizedBox(height: 18),
                copy,
              ],
            ),
    );
  }

  Widget _buildPhotoTipsStrip(HigColors c, {required bool isDesktop}) {
    const tips = [
      (
        icon: CupertinoIcons.sun_min,
        title: 'Shoot in open shade',
        body: 'Avoid harsh direct sun and strong night flash shadows.',
      ),
      (
        icon: CupertinoIcons.circle_grid_3x3,
        title: 'Keep the sticker flat',
        body: 'Use a stiff, matte 20 cm yellow disc facing the camera.',
      ),
      (
        icon: CupertinoIcons.person_crop_rectangle,
        title: 'One animal in frame',
        body: 'Stand 3–5 m straight to the side against a clean wall.',
      ),
      (
        icon: CupertinoIcons.crop,
        title: 'Show hooves to back',
        body: 'Keep the full silhouette visible with no cut-off legs.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tips for the most accurate photo',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 28 : 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Four simple yard habits cut measurement error dramatically.',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.secondaryLabel, fontSize: 15),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (ctx, cns) {
            final cols =
                cns.maxWidth >= 860 ? 4 : (cns.maxWidth >= 520 ? 2 : 1);
            Widget card(({IconData icon, String title, String body}) t) =>
                _wrapTilt(
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: c.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: c.accentSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(t.icon, size: 19, color: c.accent),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          t.title,
                          style: TextStyle(
                            color: c.label,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          t.body,
                          style: TextStyle(
                            color: c.secondaryLabel,
                            fontSize: 13.8,
                            height: 1.48,
                          ),
                        ),
                      ],
                    ),
                  ),
                  radius: 16,
                  maxDeg: 3.0,
                );

            if (cols == 4) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < tips.length; i++) ...[
                      Expanded(child: card(tips[i])),
                      if (i < tips.length - 1) const SizedBox(width: 14),
                    ],
                  ],
                ),
              );
            }
            if (cols == 2) {
              return Column(
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: card(tips[0])),
                        const SizedBox(width: 14),
                        Expanded(child: card(tips[1])),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: card(tips[2])),
                        const SizedBox(width: 14),
                        Expanded(child: card(tips[3])),
                      ],
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < tips.length; i++) ...[
                  card(tips[i]),
                  if (i < tips.length - 1) const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFaqSection(HigColors c, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Common questions',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.label,
                fontSize: isDesktop ? 28 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(18),
                boxShadow: c.cardShadow,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _faqs.length; i++) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => setState(
                        () => _openFaqIndex = _openFaqIndex == i ? null : i,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 18,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _faqs[i].q,
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 15.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                AnimatedRotation(
                                  turns: _openFaqIndex == i ? 0.5 : 0.0,
                                  duration: const Duration(milliseconds: 180),
                                  curve: HigMotion.easeOut,
                                  child: Icon(
                                    CupertinoIcons.chevron_down,
                                    size: 16,
                                    color: c.secondaryLabel,
                                  ),
                                ),
                              ],
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 180),
                              curve: HigMotion.easeOut,
                              alignment: Alignment.topLeft,
                              child: _openFaqIndex == i
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        _faqs[i].a,
                                        style: TextStyle(
                                          color: c.secondaryLabel,
                                          fontSize: 14.5,
                                          height: 1.55,
                                        ),
                                      ),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (i < _faqs.length - 1)
                      Divider(
                        height: 1,
                        indent: 22,
                        endIndent: 22,
                        color: c.separator,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResearchPortalAndCta(
    BuildContext context,
    HigColors c,
    AppState state, {
    required bool isDesktop,
    required bool authed,
  }) {
    final portalStackVisual = SizedBox(
      height: 186,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var depth = 2; depth >= 0; depth--)
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0016)
                ..rotateX(0.32)
                ..rotateZ(-0.14 + depth * 0.035)
                ..translateByDouble(
                  depth * 10.0,
                  (depth - 1) * -22.0,
                  0.0,
                  1.0,
                ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    width: 268,
                    height: 132,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: depth == 0 ? 0.17 : (0.09 - depth * 0.02),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: depth == 0 ? 0.38 : 0.16,
                        ),
                      ),
                    ),
                    child: depth == 0
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.doc_chart_fill,
                                    size: 15,
                                    color: Color(0xFF93C5FD),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      '6-Stage DIP & 3D Vision',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.95,
                                        ),
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '102 descriptors · NMI + LASSO · 21.80 kg MAE',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 11.2,
                                  height: 1.35,
                                ),
                              ),
                              const Text(
                                'kilomoo.vercel.app/research →',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Color(0xFF93C5FD),
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final researchCard = _wrapTilt(
      GestureDetector(
        onTap: state.openResearchMonograph,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Container(
            padding: EdgeInsets.all(isDesktop ? 30 : 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0B1324),
                  Color(0xFF14223D),
                  Color(0xFF0F1B33),
                ],
              ),
              boxShadow: c.cardShadow,
            ),
            child: isDesktop
                ? Row(
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Technical & Research Monograph',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.55,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Created by Muhammad Talal Khan. Open the separate engineering monograph covering CIE LAB coat subtraction, YOLOv8 segmentation & 9-keypoint pose, Apple Depth Pro point-cloud Otsu cleaning, 102 shape descriptors, and ablation benchmarks.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 14.8,
                                height: 1.56,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                AppleGlassCapsule(
                                  label: 'Read Technical Monograph →',
                                  icon: CupertinoIcons.book_fill,
                                  active: true,
                                  darkSurface: true,
                                  onTap: state.openResearchMonograph,
                                ),
                                AppleGlassCapsule(
                                  label: 'Credits & CC BY 4.0 Dataset',
                                  icon: CupertinoIcons.doc_text,
                                  darkSurface: true,
                                  onTap: () => CreditsModal.show(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(flex: 5, child: portalStackVisual),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      portalStackVisual,
                      const SizedBox(height: 12),
                      const Text(
                        'Technical & Research Monograph',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.45,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Created by Muhammad Talal Khan. Open the separate technical monograph for the full 6-stage DIP/ML mathematics, 102 descriptors, and ablation results.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 14.2,
                          height: 1.52,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AppleGlassCapsule(
                            label: 'Read Technical Monograph →',
                            icon: CupertinoIcons.book_fill,
                            active: true,
                            darkSurface: true,
                            onTap: state.openResearchMonograph,
                          ),
                          AppleGlassCapsule(
                            label: 'Credits & License',
                            icon: CupertinoIcons.doc_text,
                            darkSurface: true,
                            onTap: () => CreditsModal.show(context),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
      radius: 20,
      maxDeg: 2.0,
    );

    final actionCard = _wrapTilt(
      Container(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 34 : 22,
          vertical: isDesktop ? 28 : 22,
        ),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: c.cardShadow,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 24,
          runSpacing: 16,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ready to weigh your cattle?',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try 50 built-in cattle photos immediately or upload from your phone or computer.',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14.8,
                      height: 1.48,
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                HigButton(
                  label: 'Start Weighing Now',
                  trailingIcon: CupertinoIcons.arrow_right,
                  expand: false,
                  height: 46,
                  onPressed: authed
                      ? state.openDashboard
                      : () => state.openAuth(register: false),
                ),
                if (isApkDownloadAvailable)
                  HigButton(
                    label: 'Download Android APK',
                    icon: CupertinoIcons.arrow_down_circle,
                    secondary: true,
                    expand: false,
                    height: 46,
                    onPressed: () => downloadAndroidApk(context),
                  ),
              ],
            ),
          ],
        ),
      ),
      radius: 18,
      maxDeg: 1.8,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        researchCard,
        const SizedBox(height: 22),
        actionCard,
      ],
    );
  }

  Widget _buildClassic2DSliderCard(HigColors c, {required bool isDesktop}) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? 12 : 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: c.cardShadow,
      ),
      child: const CowScanSlider(),
    );
  }

  Widget _buildClassic3StepSwitcher(HigColors c, {required bool isDesktop}) {
    final step = _classicSteps[_activeStep];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'How it works in three quick steps',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.label,
            fontSize: isDesktop ? 30 : 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < _classicSteps.length; i++)
                AppleGlassCapsule(
                  label: _classicSteps[i].tab,
                  active: _activeStep == i,
                  onTap: () => setState(() => _activeStep = i),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: EdgeInsets.all(isDesktop ? 28 : 20),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            boxShadow: c.cardShadow,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(step.icon, size: 24, color: c.accent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        color: c.label,
                        fontSize: 18.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step.body,
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 14.8,
                        height: 1.54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context, HigColors c, AppState state) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Text(
            'KiloMoo  ·  Created by Muhammad Talal Khan',
            style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
          ),
          Wrap(
            spacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (isApkDownloadAvailable)
                TextButton.icon(
                  onPressed: () => downloadAndroidApk(context),
                  icon: Icon(
                    CupertinoIcons.arrow_down_to_line,
                    size: 14,
                    color: c.secondaryLabel,
                  ),
                  label: Text(
                    'Download Android APK',
                    style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                  ),
                ),
              TextButton(
                onPressed: state.openResearchMonograph,
                child: Text(
                  'Technical & Research Details',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                ),
              ),
              TextButton.icon(
                onPressed: () => CreditsModal.show(context),
                icon: Icon(
                  CupertinoIcons.doc_text,
                  size: 14,
                  color: c.secondaryLabel,
                ),
                label: Text(
                  'Credits & Dataset License',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlainFeatureChip extends StatelessWidget {
  const _PlainFeatureChip({required this.label, required this.colors});
  final String label;
  final HigColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
      decoration: BoxDecoration(
        color: colors.surfaceWell,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.label,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProblemPoint extends StatelessWidget {
  const _ProblemPoint({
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
                    fontSize: 14.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.6,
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

class _AudienceRow extends StatelessWidget {
  const _AudienceRow({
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
                  height: 1.44,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MethodCompareRow extends StatelessWidget {
  const _MethodCompareRow({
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
                      fontSize: 14.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    gear,
                    style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    stress,
                    style: TextStyle(color: c.secondaryLabel, fontSize: 13.8),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    speed,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: highlight ? c.accent : c.label,
                      fontSize: 13.8,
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
                    fontSize: 14.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$gear  ·  $speed',
                  style: TextStyle(color: c.secondaryLabel, fontSize: 13.4),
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

/// Restrained Frosted Apple-Glass Public Navbar.
/// Note: When signed in, `Back to Dashboard` is NOT crammed into this navbar —
/// instead `FloatingBackToDashboardPill` floats cleanly at bottom-right!
class PublicTopBar extends StatelessWidget {
  const PublicTopBar({
    super.key,
    required this.activeTab,
    required this.onOverview,
    required this.onAbout,
    required this.onSignIn,
    required this.onGetStarted,
    this.onModel3D,
    this.onPipeline,
    this.onResearch,
    this.floatingPill = false,
  });

  final String activeTab;
  final VoidCallback onOverview;
  final VoidCallback onAbout;
  final VoidCallback onSignIn;
  final VoidCallback onGetStarted;
  final VoidCallback? onModel3D;
  final VoidCallback? onPipeline;
  final VoidCallback? onResearch;
  final bool floatingPill;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final authed = state.isAuthenticated;
    final viewportW = MediaQuery.sizeOf(context).width;
    final compact = viewportW < 820;
    final veryNarrow = viewportW < 410;
    final horizontalPad = (viewportW * 0.045).clamp(18.0, 56.0);

    final inner = Row(
      children: [
        GestureDetector(
          onTap: onOverview,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: AppLogo(
              size: compact ? 27 : 34,
              showWordmark: !veryNarrow || viewportW >= 340,
              showSubtitle: viewportW >= 460,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!compact && onModel3D != null)
                    _NavTabLink(
                      label: '3D Model',
                      active: false,
                      onTap: onModel3D!,
                    ),
                  _NavTabLink(
                    label: compact ? 'Why' : 'Why KiloMoo',
                    active: activeTab == 'about',
                    onTap: onAbout,
                  ),
                  if (!compact && onPipeline != null)
                    _NavTabLink(
                      label: '3D Pipeline',
                      active: false,
                      onTap: onPipeline!,
                    ),
                  _NavTabLink(
                    label: 'Research',
                    active: activeTab == 'research',
                    onTap: onResearch ?? state.openResearchMonograph,
                  ),
                  if (!compact)
                    _NavTabLink(
                      label: 'Credits',
                      active: false,
                      onTap: () => CreditsModal.show(context),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (!authed) ...[
          if (!compact) ...[
            const SizedBox(width: 6),
            Container(width: 1, height: 18, color: c.separator),
            const SizedBox(width: 6),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
              onPressed: onSignIn,
              child: Text(
                'Sign In',
                style: TextStyle(
                  color: c.label,
                  fontSize: 14.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          SizedBox(width: compact ? 4 : 8),
          HigButton(
            label: compact ? 'Sign In' : 'Get Started',
            expand: false,
            height: compact ? 34 : 38,
            onPressed: compact ? onSignIn : onGetStarted,
          ),
        ],
      ],
    );

    final skipBlur = shouldSkipRealtimeBackdropBlur(context);
    if (floatingPill) {
      final pillRadius = BorderRadius.circular(compact ? 18 : 99);
      final pillCard = Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 18,
          vertical: compact ? 7 : 8,
        ),
        decoration: BoxDecoration(
          color: c.isDark
              ? const Color(0xFF141923).withValues(alpha: skipBlur ? 0.94 : 0.78)
              : Colors.white.withValues(alpha: skipBlur ? 0.95 : 0.78),
          borderRadius: pillRadius,
          border: Border.all(
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.14)
                : (skipBlur ? c.separator : Colors.white.withValues(alpha: 0.94)),
          ),
          boxShadow: c.cardShadow,
        ),
        child: inner,
      );
      return RepaintBoundary(
        child: skipBlur
            ? pillCard
            : ClipRRect(
                borderRadius: pillRadius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: pillCard,
                ),
              ),
      );
    }

    final barContainer = Container(
      decoration: BoxDecoration(
        color: c.isDark
            ? const Color(0xFF141923).withValues(alpha: skipBlur ? 0.94 : 0.78)
            : Colors.white.withValues(alpha: skipBlur ? 0.95 : 0.78),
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
              child: inner,
            ),
          ),
        ),
      ),
    );
    return RepaintBoundary(
      child: skipBlur
          ? barContainer
          : ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: barContainer,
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
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 820;
    final phoneCompact = width < 440;
    return TextButton(
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: phoneCompact ? 6 : (narrow ? 8 : 10),
          vertical: 6,
        ),
        minimumSize: Size.zero,
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: active ? c.label : c.secondaryLabel,
              fontSize: phoneCompact ? 13.0 : (narrow ? 13.4 : 14.2),
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          AnimatedContainer(
            duration: HigMotion.quick,
            curve: HigMotion.easeOut,
            width: active ? 16 : 0,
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
