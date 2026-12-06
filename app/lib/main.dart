import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/auth_screen.dart';
import 'screens/capture_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sticker_guide_screen.dart';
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
      title: 'CattleWeight — AI Vision Scale',
      debugShowCheckedModeBanner: false,
      theme: AppleHigTheme.light(),
      darkTheme: AppleHigTheme.dark(),
      themeMode: state.themeMode,
      home: !state.initialized
          ? const _SplashScreen()
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: state.isAuthenticated
                  ? const AdaptiveNavigationShell(key: ValueKey('shell'))
                  : const AuthScreen(key: ValueKey('auth')),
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
              AppLogo(size: 62),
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

class _AdaptiveNavigationShellState extends State<AdaptiveNavigationShell> {
  int _tabIndex = 0;
  int? _preselectedAnimalId;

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
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;

    final pages = [
      HomeScreen(
        key: const ValueKey('page-herd'),
        onStartCapture: _openWeighTab,
      ),
      CaptureScreen(
        key: const ValueKey('page-weigh'),
        preselectedAnimalId: _preselectedAnimalId,
      ),
      const StickerGuideScreen(key: ValueKey('page-sticker')),
      const SettingsScreen(key: ValueKey('page-settings')),
    ];

    final pageSwitcher = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: pages[_tabIndex],
    );

    if (isDesktop) {
      return Scaffold(
        body: AuroraBackground(
          child: Row(
            children: [
              ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    width: 272,
                    decoration: BoxDecoration(
                      color: c.isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.white.withValues(alpha: 0.78),
                      border: Border(
                        right: BorderSide(color: c.separator, width: 1.0),
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: AppLogo(size: 40, showWordmark: true),
                            ),
                            const SizedBox(height: 30),
                            _SidebarItem(
                              icon: CupertinoIcons.square_grid_2x2_fill,
                              label: 'Herd Overview',
                              selected: _tabIndex == 0,
                              onTap: () => setState(() => _tabIndex = 0),
                            ),
                            const SizedBox(height: 6),
                            _SidebarItem(
                              icon: CupertinoIcons.viewfinder_circle_fill,
                              label: 'Weigh Cattle',
                              selected: _tabIndex == 1,
                              onTap: () => setState(() => _tabIndex = 1),
                            ),
                            const SizedBox(height: 6),
                            _SidebarItem(
                              icon: CupertinoIcons.circle_grid_hex_fill,
                              label: 'Sticker Guide',
                              selected: _tabIndex == 2,
                              onTap: () => setState(() => _tabIndex = 2),
                            ),
                            const SizedBox(height: 6),
                            _SidebarItem(
                              icon: CupertinoIcons.slider_horizontal_3,
                              label: 'Settings',
                              selected: _tabIndex == 3,
                              onTap: () => setState(() => _tabIndex = 3),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    c.accent.withValues(alpha: 0.16),
                                    c.indigo.withValues(alpha: 0.08),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: c.accent.withValues(alpha: 0.30),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    CupertinoIcons.sparkles,
                                    size: 16,
                                    color: c.cyan,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.inferenceMode == 'real_models'
                                          ? 'AI Engine: Active'
                                          : 'Mode: Demo Stub',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: c.label,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (state.currentUser != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: c.tertiaryFill,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: c.separator),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        gradient: c.primaryGradient,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          state.currentUser!.fullName.isNotEmpty
                                              ? state.currentUser!.fullName[0]
                                                    .toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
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
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            state.currentUser!.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: c.secondaryLabel,
                                              fontSize: 11.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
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
      body: AuroraBackground(child: SafeArea(child: pageSwitcher)),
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
              onTap: (idx) => setState(() => _tabIndex = idx),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: c.isDark ? c.cyan : c.accent,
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
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            gradient: widget.selected ? c.buttonGradient : null,
            color: !widget.selected && _hovered ? c.tertiaryFill : null,
            borderRadius: BorderRadius.circular(12),
            boxShadow: widget.selected
                ? [
                    BoxShadow(
                      color: c.accent.withValues(alpha: 0.32),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 19,
                color: widget.selected ? Colors.white : c.secondaryLabel,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.selected ? Colors.white : c.label,
                    fontSize: 14,
                    fontWeight: widget.selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
