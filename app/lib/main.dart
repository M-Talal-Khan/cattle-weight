import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/prediction.dart';
import 'screens/about_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/capture_screen.dart';
import 'screens/home_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sticker_guide_screen.dart';
import 'screens/technical_monograph_screen.dart';
import 'state/app_state.dart';
import 'theme/apple_hig.dart';
import 'widgets/app_logo.dart';
import 'widgets/hig_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..loadSettings(),
      child: const CattleWeightApp(),
    ),
  );
}

class CattleWeightApp extends StatelessWidget {
  const CattleWeightApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'KiloMoo — Smart Cattle Scale',
      debugShowCheckedModeBanner: false,
      theme: AppleHigTheme.light(),
      darkTheme: AppleHigTheme.dark(),
      themeMode: state.themeMode,
      themeAnimationDuration: HigMotion.panel,
      themeAnimationCurve: HigMotion.easeOut,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
      ),
      home: !state.initialized
          ? const _SplashScreen()
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 210),
              reverseDuration: const Duration(milliseconds: 170),
              switchInCurve: HigMotion.easeOut,
              switchOutCurve: Curves.easeOut,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              child: state.standaloneResearchView
                  ? const TechnicalMonographScreen(
                      key: ValueKey('standalone-research'),
                      isPublic: true,
                    )
                  : (!state.showPublicPages
                        ? const AdaptiveNavigationShell(key: ValueKey('shell'))
                        : switch (state.publicRoute) {
                            PublicRoute.landing => const LandingScreen(
                              key: ValueKey('landing'),
                            ),
                            PublicRoute.about => const LandingScreen(
                              key: ValueKey('landing-about'),
                              initialSection: 1,
                            ),
                            PublicRoute.research =>
                              const TechnicalMonographScreen(
                                key: ValueKey('public-research'),
                                isPublic: true,
                              ),
                            PublicRoute.auth => const AuthScreen(
                              key: ValueKey('auth'),
                            ),
                          }),
            ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: AuroraBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLogo(size: 56),
              SizedBox(height: 18),
              CupertinoActivityIndicator(radius: 13),
            ],
          ),
        ),
      ),
    );
  }
}

class AdaptiveNavigationShell extends StatefulWidget {
  const AdaptiveNavigationShell({super.key});

  @override
  State<AdaptiveNavigationShell> createState() =>
      _AdaptiveNavigationShellState();
}

class _AdaptiveNavigationShellState extends State<AdaptiveNavigationShell>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  int? _preselectedAnimalId;
  bool _sidebarCollapsed = false;
  late final AnimationController _tabFade;
  late final Animation<double> _tabOpacity;

  @override
  void initState() {
    super.initState();
    _tabFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 145),
      value: 1.0,
    );
    _tabOpacity = Tween<double>(
      begin: 0.86,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _tabFade, curve: HigMotion.easeOut));
  }

  @override
  void dispose() {
    _tabFade.dispose();
    super.dispose();
  }

  void _selectTab(int idx, {int? preselectedAnimalId}) {
    if (idx == _tabIndex && preselectedAnimalId == _preselectedAnimalId) return;
    setState(() {
      _tabIndex = idx;
      if (preselectedAnimalId != null) {
        _preselectedAnimalId = preselectedAnimalId;
      }
    });
    _tabFade.forward(from: 0.0);
  }

  void _openWeighTab({int? preselectedAnimalId}) {
    _selectTab(1, preselectedAnimalId: preselectedAnimalId);
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();

    final activeQueueTotal =
        state.queueAwaitingApprovalCount + state.queueProcessingCount;

    final pages = [
      HomeScreen(
        key: const ValueKey('page-herd'),
        onStartCapture: _openWeighTab,
      ),
      CaptureScreen(
        key: const ValueKey('page-weigh'),
        preselectedAnimalId: _preselectedAnimalId,
        onOpenStickerGuide: () => _selectTab(2),
      ),
      const StickerGuideScreen(key: ValueKey('page-sticker')),
      const AboutScreen(key: ValueKey('page-about')),
      const SettingsScreen(key: ValueKey('page-settings')),
    ];

    // Keep all 5 dashboard tabs mounted in IndexedStack (zero remounts, zero flicker,
    // preserves scroll & queue state) with a silky 145ms container fade on tab switch.
    final pageSwitcher = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: FadeTransition(
            opacity: _tabOpacity,
            child: IndexedStack(
              index: _tabIndex,
              children: pages,
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < 600;
        final isTablet = width >= 600 && width <= 1200;

        if (!isMobile) {
          final collapsed = isTablet ? true : _sidebarCollapsed;
          final railWidth = collapsed ? 76.0 : 256.0;
          return Scaffold(
            body: AuroraBackground(
              calmMode: true,
              child: Row(
                children: [
                  ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: AnimatedContainer(
                        duration: HigMotion.panel,
                        curve: HigMotion.easeOut,
                        width: railWidth,
                        decoration: BoxDecoration(
                          color: c.cardSolid,
                          border: Border(
                            right: BorderSide(color: c.separator, width: 1.0),
                          ),
                        ),
                        child: SafeArea(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              collapsed ? 12 : 16,
                              20,
                              collapsed ? 12 : 16,
                              16,
                            ),
                            child: Column(
                              crossAxisAlignment: collapsed
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.stretch,
                              children: [
                                // Header with clickable Logo (-> Home) + Collapse Toggle
                                if (collapsed)
                                  Column(
                                    children: [
                                      Tooltip(
                                        message: 'Go to Home page',
                                        child: MouseRegion(
                                          cursor: SystemMouseCursors.click,
                                          child: GestureDetector(
                                            onTap: state.openLanding,
                                            child: const AppLogo(size: 36),
                                          ),
                                        ),
                                      ),
                                      if (!isTablet) ...[
                                        const SizedBox(height: 12),
                                        IconButton(
                                          tooltip: 'Expand sidebar',
                                          icon: Icon(
                                            CupertinoIcons.sidebar_left,
                                            size: 18,
                                            color: c.secondaryLabel,
                                          ),
                                          onPressed: () => setState(
                                            () => _sidebarCollapsed = false,
                                          ),
                                        ),
                                      ],
                                    ],
                                  )
                                else
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            left: 4,
                                          ),
                                          child: Tooltip(
                                            message: 'Go to Home page',
                                            child: MouseRegion(
                                              cursor: SystemMouseCursors.click,
                                              child: GestureDetector(
                                                onTap: state.openLanding,
                                                child: const AppLogo(
                                                  size: 36,
                                                  showWordmark: true,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Collapse sidebar',
                                        icon: Icon(
                                          CupertinoIcons.sidebar_left,
                                          size: 18,
                                          color: c.secondaryLabel,
                                        ),
                                        onPressed: () => setState(
                                          () => _sidebarCollapsed = true,
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 24),
                                _SidebarItem(
                                  icon: CupertinoIcons.square_grid_2x2_fill,
                                  label: 'My Herd',
                                  collapsed: collapsed,
                                  selected: _tabIndex == 0,
                                  onTap: () => _selectTab(0),
                                ),
                                const SizedBox(height: 6),
                                _SidebarItem(
                                  icon: CupertinoIcons.viewfinder_circle_fill,
                                  label: 'Weigh Cattle',
                                  badgeCount: activeQueueTotal,
                                  collapsed: collapsed,
                                  selected: _tabIndex == 1,
                                  onTap: () => _selectTab(1),
                                ),
                                const SizedBox(height: 6),
                                _SidebarItem(
                                  icon: CupertinoIcons.circle_grid_hex_fill,
                                  label: 'Sticker Guide',
                                  collapsed: collapsed,
                                  selected: _tabIndex == 2,
                                  onTap: () => _selectTab(2),
                                ),
                                const SizedBox(height: 6),
                                _SidebarItem(
                                  icon: CupertinoIcons.info_circle_fill,
                                  label: 'About',
                                  collapsed: collapsed,
                                  selected: _tabIndex == 3,
                                  onTap: () => _selectTab(3),
                                ),
                                const SizedBox(height: 6),
                                _SidebarItem(
                                  icon: CupertinoIcons.slider_horizontal_3,
                                  label: 'Settings',
                                  collapsed: collapsed,
                                  selected: _tabIndex == 4,
                                  onTap: () => _selectTab(4),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    color: c.separator,
                                  ),
                                ),
                                _SidebarItem(
                                  icon: CupertinoIcons.house,
                                  label: 'Home Page',
                                  collapsed: collapsed,
                                  selected: false,
                                  onTap: state.openLanding,
                                ),
                                const Spacer(),
                                if (collapsed) ...[
                              Tooltip(
                                message: state.inferenceMode == 'real_models'
                                    ? 'AI Models Ready'
                                    : 'Demo Stub Mode',
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: c.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              if (state.currentUser != null) ...[
                                const SizedBox(height: 14),
                                Tooltip(
                                  message:
                                      '${state.currentUser!.fullName} (${state.currentUser!.email})',
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: c.tertiaryFill,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: c.separator),
                                    ),
                                    child: Center(
                                      child: Text(
                                        state.currentUser!.fullName.isNotEmpty
                                            ? state.currentUser!.fullName[0]
                                                  .toUpperCase()
                                            : 'U',
                                        style: TextStyle(
                                          color: c.label,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              IconButton(
                                tooltip: 'Sign Out',
                                icon: Icon(
                                  CupertinoIcons.square_arrow_right,
                                  size: 19,
                                  color: c.red,
                                ),
                                onPressed: state.signOut,
                              ),
                            ] else ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.surfaceWell,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: c.accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          'Unit: ${state.weightUnit.symbol}  •  ${state.inferenceMode == 'real_models' ? 'Ready' : 'Demo'}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: c.secondaryLabel,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (state.currentUser != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: c.surfaceWell,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: c.isDark
                                              ? Colors.white12
                                              : const Color(0xFFE2E8F0),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            state
                                                    .currentUser!
                                                    .fullName
                                                    .isNotEmpty
                                                ? state.currentUser!.fullName[0]
                                                      .toUpperCase()
                                                : 'U',
                                            style: TextStyle(
                                              color: c.label,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              state.currentUser!.fullName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: c.label,
                                                fontSize: 12.8,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              state.currentUser!.email,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: c.secondaryLabel,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              _SidebarItem(
                                icon: CupertinoIcons.square_arrow_right,
                                label: 'Sign Out',
                                collapsed: false,
                                selected: false,
                                destructive: true,
                                onTap: state.signOut,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: pageSwitcher),
            ],
          ),
            ),
          );
    }

    return Scaffold(
      body: AuroraBackground(
        calmMode: true,
        child: SafeArea(
          child: Column(
            children: [
              // Compact mobile brand bar so signed-in phone users can tap KiloMoo -> Home
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: c.cardSolid.withValues(alpha: 0.88),
                  border: Border(
                    bottom: BorderSide(color: c.separator, width: 0.8),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: state.openLanding,
                          behavior: HitTestBehavior.opaque,
                          child: const AppLogo(size: 28, showWordmark: true),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: c.surfaceWell,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      onPressed: state.openLanding,
                      icon: Icon(
                        CupertinoIcons.house,
                        size: 13.5,
                        color: c.accent,
                      ),
                      label: Text(
                        'Home',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 12.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: pageSwitcher),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: c.cardSolid.withValues(alpha: 0.90),
              border: Border(top: BorderSide(color: c.separator, width: 0.8)),
            ),
            child: BottomNavigationBar(
              currentIndex: _tabIndex,
              onTap: (idx) => _selectTab(idx),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: c.label,
              unselectedItemColor: c.secondaryLabel,
              selectedFontSize: 11.5,
              unselectedFontSize: 11.5,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.square_grid_2x2),
                  activeIcon: Icon(CupertinoIcons.square_grid_2x2_fill),
                  label: 'Herd',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.viewfinder),
                  activeIcon: Icon(CupertinoIcons.viewfinder_circle_fill),
                  label: 'Weigh',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.circle_grid_hex),
                  activeIcon: Icon(CupertinoIcons.circle_grid_hex_fill),
                  label: 'Sticker',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.info_circle),
                  activeIcon: Icon(CupertinoIcons.info_circle_fill),
                  label: 'About',
                ),
                BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.slider_horizontal_3),
                  activeIcon: Icon(CupertinoIcons.slider_horizontal_3),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
      },
    );
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    this.badgeCount = 0,
    required this.collapsed,
    required this.selected,
    this.destructive = false,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int badgeCount;
  final bool collapsed;
  final bool selected;
  final bool destructive;
  final VoidCallback onTap;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final fgColor = widget.destructive
        ? c.red
        : (widget.selected ? c.label : c.secondaryLabel);
    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: widget.collapsed ? 0 : 14,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: widget.destructive
                ? (_hovered ? c.red.withValues(alpha: 0.10) : Colors.transparent)
                : (widget.selected
                      ? (c.isDark ? Colors.white12 : const Color(0xFFE8ECF4))
                      : (_hovered ? c.tertiaryFill : Colors.transparent)),
            borderRadius: BorderRadius.circular(11),
          ),
          child: widget.collapsed
              ? Center(
                  child: Icon(
                    widget.icon,
                    size: 20,
                    color: fgColor,
                  ),
                )
              : Row(
                  children: [
                    Icon(
                      widget.icon,
                      size: 18,
                      color: fgColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 15,
                          fontWeight: (widget.selected || widget.destructive)
                              ? FontWeight.w600
                              : FontWeight.w500,
                          letterSpacing: -0.15,
                        ),
                      ),
                    ),
                    if (widget.badgeCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.accent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${widget.badgeCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );

    if (!widget.collapsed) return item;
    return Tooltip(message: widget.label, child: item);
  }
}
