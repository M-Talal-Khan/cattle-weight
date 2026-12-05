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
      title: 'CattleWeight',
      debugShowCheckedModeBanner: false,
      theme: AppleHigTheme.light(),
      darkTheme: AppleHigTheme.dark(),
      themeMode: state.themeMode,
      home: !state.initialized
          ? const _SplashScreen()
          : (state.isAuthenticated
                ? const AdaptiveNavigationShell()
                : const AuthScreen()),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(size: 58),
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
    final isDesktop = MediaQuery.sizeOf(context).width >= 820;

    final pages = [
      HomeScreen(onStartCapture: _openWeighTab),
      CaptureScreen(preselectedAnimalId: _preselectedAnimalId),
      const StickerGuideScreen(),
      const SettingsScreen(),
    ];

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 264,
              decoration: BoxDecoration(
                color: c.card,
                border: Border(
                  right: BorderSide(color: c.separator, width: 0.8),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: AppLogo(size: 38, showWordmark: true),
                      ),
                      const SizedBox(height: 28),
                      _SidebarItem(
                        icon: CupertinoIcons.square_grid_2x2_fill,
                        label: 'Herd Overview',
                        selected: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      const SizedBox(height: 4),
                      _SidebarItem(
                        icon: CupertinoIcons.viewfinder,
                        label: 'Weigh Cattle',
                        selected: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      const SizedBox(height: 4),
                      _SidebarItem(
                        icon: CupertinoIcons.circle_grid_hex_fill,
                        label: 'Sticker Guide',
                        selected: _tabIndex == 2,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                      const SizedBox(height: 4),
                      _SidebarItem(
                        icon: CupertinoIcons.gear_alt_fill,
                        label: 'Settings',
                        selected: _tabIndex == 3,
                        onTap: () => setState(() => _tabIndex = 3),
                      ),
                      const Spacer(),
                      if (state.currentUser != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.tertiaryFill,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.person_crop_circle_fill,
                                color: c.accent,
                                size: 28,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.currentUser!.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: c.label,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      state.currentUser!.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: c.secondaryLabel,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: pages[_tabIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(child: pages[_tabIndex]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.card,
          border: Border(top: BorderSide(color: c.separator, width: 0.8)),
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
              icon: Icon(CupertinoIcons.gear_alt),
              activeIcon: Icon(CupertinoIcons.gear_alt_fill),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? c.accent.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? c.accent : c.secondaryLabel,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? c.accent : c.label,
                    fontSize: 14.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
