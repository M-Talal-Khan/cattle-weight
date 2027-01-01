import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/prediction.dart';
import 'screens/auth_screen.dart' deferred as auth_lib;
import 'screens/dashboard_shell.dart' deferred as dashboard_lib;
import 'screens/landing_screen.dart';
import 'screens/technical_monograph_screen.dart' deferred as research_lib;
import 'state/app_state.dart';
import 'theme/apple_hig.dart';
import 'widgets/app_logo.dart';
import 'widgets/deferred_loader.dart';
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

@visibleForTesting
Future<void> preloadDeferredRoutesForTest() => Future.wait([
  auth_lib.loadLibrary(),
  dashboard_lib.loadLibrary(),
  research_lib.loadLibrary(),
]);

class CattleWeightApp extends StatefulWidget {
  const CattleWeightApp({super.key});

  @override
  State<CattleWeightApp> createState() => _CattleWeightAppState();
}

class _CattleWeightAppState extends State<CattleWeightApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (!mounted) return;
    final appState = context.read<AppState>();
    if (lifecycleState == AppLifecycleState.resumed) {
      unawaited(appState.checkSessionIdleTimeout());
    } else if (lifecycleState == AppLifecycleState.paused ||
        lifecycleState == AppLifecycleState.inactive) {
      unawaited(appState.flushLastActivity());
    }
  }

  ScrollPhysics _platformScrollPhysics() {
    // Use native ClampingScrollPhysics on Android & Chrome Mobile so touch
    // scrolling matches Chrome's native fling deceleration without rubber-band drag;
    // keep BouncingScrollPhysics strictly for iOS / macOS.
    final isApple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    if (isApple) {
      return const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );
    }
    return const ClampingScrollPhysics();
  }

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
        physics: _platformScrollPhysics(),
      ),
      builder: (context, child) {
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => context.read<AppState>().recordUserActivity(),
          child: child ?? const SizedBox.shrink(),
        );
      },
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
                  ? DeferredLoader(
                      key: const ValueKey('standalone-research'),
                      loadLibrary: research_lib.loadLibrary,
                      builder: () => research_lib.TechnicalMonographScreen(
                        isPublic: true,
                      ),
                    )
                  : (!state.showPublicPages
                        ? DeferredLoader(
                            key: const ValueKey('shell'),
                            loadLibrary: dashboard_lib.loadLibrary,
                            builder: () =>
                                dashboard_lib.AdaptiveNavigationShell(),
                          )
                        : switch (state.publicRoute) {
                            PublicRoute.landing => const LandingScreen(
                              key: ValueKey('landing'),
                            ),
                            PublicRoute.about => const LandingScreen(
                              key: ValueKey('landing-about'),
                              initialSection: 1,
                            ),
                            PublicRoute.research => DeferredLoader(
                              key: const ValueKey('public-research'),
                              loadLibrary: research_lib.loadLibrary,
                              builder: () =>
                                  research_lib.TechnicalMonographScreen(
                                    isPublic: true,
                                  ),
                            ),
                            PublicRoute.auth => DeferredLoader(
                              key: const ValueKey('auth'),
                              loadLibrary: auth_lib.loadLibrary,
                              builder: () => auth_lib.AuthScreen(),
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
