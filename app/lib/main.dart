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
              duration: HigMotion.panel,
              switchInCurve: HigMotion.easeOut,
              switchOutCurve: HigMotion.easeOut,
              child: state.standaloneResearchView
                  ? const TechnicalMonographScreen(
                      key: ValueKey('standalone-research'),
                      isPublic: true,
                    )
                  : (state.isAuthenticated
                        ? const AdaptiveNavigationShell(key: ValueKey('shell'))
                        : switch (state.publicRoute) {
                            PublicRoute.landing => const LandingScreen(
                              key: ValueKey('landing'),
                            ),
                            PublicRoute.about => const AboutScreen(
                              key: ValueKey('public-about'),
                              isPublic: true,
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
    final c = HigColors.of(context);
    return Scaffold(
      backgroundColor: c.canvas,
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(size: 56),
            SizedBox(height: 18),
            CupertinoActivityIndicator(radius: 13),
          ],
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

class _AdaptiveNavigationShellState extends State<AdaptiveNavigationShell> {
  int _tabIndex = 0;
  int? _preselectedAnimalId;
  bool _sidebarCollapsed = false;

  void _openWeighTab({int? preselectedAnimalId}) {
    setState(() {
      _preselectedAnimalId = preselectedAnimalId;
      _tabIndex = 1;
    });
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
        onOpenStickerGuide: () => setState(() => _tabIndex = 2),
      ),
      const StickerGuideScreen(key: ValueKey('page-sticker')),
      AboutScreen(
        key: const ValueKey('page-about'),
        onStartCapture: () => _openWeighTab(),
        onOpenStickerGuide: () => setState(() => _tabIndex = 2),
      ),
      const SettingsScreen(key: ValueKey('page-settings')),
    ];

    final pageSwitcher = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: AnimatedSwitcher(
            duration: HigMotion.quick,
            switchInCurve: HigMotion.easeOut,
            switchOutCurve: HigMotion.easeOut,
            child: pages[_tabIndex],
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
          final railWidth = collapsed ? 72.0 : 244.0;
          return Scaffold(
            backgroundColor: c.canvas,
            body: Row(
              children: [
                // Deep Logo Midnight Navy Navigation Rail
                AnimatedContainer(
                  duration: HigMotion.panel,
                  curve: HigMotion.easeOut,
                  width: railWidth,
                  color: c.brandInk,
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        collapsed ? 10 : 14,
                        18,
                        collapsed ? 10 : 14,
                        14,
                      ),
                      child: Column(
                        crossAxisAlignment: collapsed
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.stretch,
                        children: [
                          if (collapsed)
                            Column(
                              children: [
                                const AppLogo(size: 34, onDark: true),
                                if (!isTablet) ...[
                                  const SizedBox(height: 10),
                                  IconButton(
                                    tooltip: 'Expand sidebar',
                                    icon: const Icon(
                                      CupertinoIcons.sidebar_left,
                                      size: 18,
                                      color: Color(0xFF9FB2CE),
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
                                const Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: AppLogo(
                                      size: 34,
                                      showWordmark: true,
                                      onDark: true,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Collapse sidebar',
                                  icon: const Icon(
                                    CupertinoIcons.sidebar_left,
                                    size: 18,
                                    color: Color(0xFF9FB2CE),
                                  ),
                                  onPressed: () => setState(
                                    () => _sidebarCollapsed = true,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 20),
                          const Divider(height: 1, color: Colors.white12),
                          const SizedBox(height: 16),
                          _SidebarItem(
                            icon: CupertinoIcons.square_grid_2x2_fill,
                            label: 'My Herd',
                            collapsed: collapsed,
                            selected: _tabIndex == 0,
                            onTap: () => setState(() => _tabIndex = 0),
                          ),
                          const SizedBox(height: 4),
                          _SidebarItem(
                            icon: CupertinoIcons.viewfinder_circle_fill,
                            label: 'Weigh Cattle',
                            badgeCount: activeQueueTotal,
                            collapsed: collapsed,
                            selected: _tabIndex == 1,
                            onTap: () => setState(() => _tabIndex = 1),
                          ),
                          const SizedBox(height: 4),
                          _SidebarItem(
                            icon: CupertinoIcons.circle_grid_hex_fill,
                            label: 'Sticker Guide',
                            collapsed: collapsed,
                            selected: _tabIndex == 2,
                            onTap: () => setState(() => _tabIndex = 2),
                          ),
                          const SizedBox(height: 4),
                          _SidebarItem(
                            icon: CupertinoIcons.info_circle_fill,
                            label: 'About',
                            collapsed: collapsed,
                            selected: _tabIndex == 3,
                            onTap: () => setState(() => _tabIndex = 3),
                          ),
                          const SizedBox(height: 4),
                          _SidebarItem(
                            icon: CupertinoIcons.slider_horizontal_3,
                            label: 'Settings',
                            collapsed: collapsed,
                            selected: _tabIndex == 4,
                            onTap: () => setState(() => _tabIndex = 4),
                          ),
                          const Spacer(),
                          const Divider(height: 1, color: Colors.white12),
                          const SizedBox(height: 12),
                          if (collapsed) ...[
                            Tooltip(
                              message: state.inferenceMode == 'real_models'
                                  ? 'AI Models Ready'
                                  : 'Demo Stub Mode',
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: state.inferenceMode == 'real_models'
                                      ? const Color(0xFF38C870)
                                      : const Color(0xFFF59E0B),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            IconButton(
                              tooltip: 'Sign Out',
                              icon: const Icon(
                                CupertinoIcons.square_arrow_right,
                                size: 19,
                                color: Color(0xFFFCA5A5),
                              ),
                              onPressed: state.signOut,
                            ),
                          ] else ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color:
                                          state.inferenceMode == 'real_models'
                                          ? const Color(0xFF38C870)
                                          : const Color(0xFFF59E0B),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${state.weightUnit.symbol}  ·  ${state.inferenceMode == 'real_models' ? 'Server Ready' : 'Demo Mode'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFB4C3DC),
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (state.currentUser != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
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
                                          state
                                                  .currentUser!
                                                  .fullName
                                                  .isNotEmpty
                                              ? state.currentUser!.fullName[0]
                                                    .toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            state.currentUser!.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            state.currentUser!.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF9FB2CE),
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
                            const SizedBox(height: 6),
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
                Expanded(child: pageSwitcher),
              ],
            ),
          );
        }

        // Mobile Bottom Navigation Bar — sharp hairline, Logo Cobalt active
        return Scaffold(
          backgroundColor: c.canvas,
          body: SafeArea(child: pageSwitcher),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: c.cardSolid,
              border: Border(top: BorderSide(color: c.separator, width: 1.0)),
            ),
            child: BottomNavigationBar(
              currentIndex: _tabIndex,
              onTap: (idx) => setState(() => _tabIndex = idx),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: c.accent,
              unselectedItemColor: c.secondaryLabel,
              selectedFontSize: 11.5,
              unselectedFontSize: 11.5,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.square_grid_2x2),
                  activeIcon: Icon(CupertinoIcons.square_grid_2x2_fill),
                  label: 'Herd',
                ),
                BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: activeQueueTotal > 0,
                    label: Text('$activeQueueTotal'),
                    backgroundColor: c.accent,
                    child: const Icon(CupertinoIcons.viewfinder),
                  ),
                  activeIcon: Badge(
                    isLabelVisible: activeQueueTotal > 0,
                    label: Text('$activeQueueTotal'),
                    backgroundColor: c.accent,
                    child: const Icon(CupertinoIcons.viewfinder_circle_fill),
                  ),
                  label: 'Weigh',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.circle_grid_hex),
                  activeIcon: Icon(CupertinoIcons.circle_grid_hex_fill),
                  label: 'Sticker',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.info_circle),
                  activeIcon: Icon(CupertinoIcons.info_circle_fill),
                  label: 'About',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(CupertinoIcons.slider_horizontal_3),
                  activeIcon: Icon(CupertinoIcons.slider_horizontal_3),
                  label: 'Settings',
                ),
              ],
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
    final fgColor = widget.destructive
        ? const Color(0xFFFCA5A5)
        : (widget.selected ? Colors.white : const Color(0xFFB4C3DC));

    final bgColor = widget.destructive
        ? (_hovered ? const Color(0x28EF4444) : Colors.transparent)
        : (widget.selected
              ? const Color(0xFF2B56C6)
              : (_hovered
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.transparent));

    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: HigMotion.quick,
          curve: HigMotion.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: widget.collapsed ? 0 : 12,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: widget.collapsed
              ? Center(
                  child: Icon(widget.icon, size: 19, color: fgColor),
                )
              : Row(
                  children: [
                    Icon(widget.icon, size: 18, color: fgColor),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 14.2,
                          fontWeight: (widget.selected || widget.destructive)
                              ? FontWeight.w700
                              : FontWeight.w500,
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
                          color: const Color(0xFF38C870),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${widget.badgeCount}',
                          style: const TextStyle(
                            color: Color(0xFF0A1633),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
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
