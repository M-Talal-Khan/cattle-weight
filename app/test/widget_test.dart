import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cattleweight/main.dart';
import 'package:cattleweight/models/prediction.dart';
import 'package:cattleweight/state/app_state.dart';
import 'package:cattleweight/theme/apple_hig.dart';
import 'package:cattleweight/widgets/cow_scan_slider.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'AppState defaults to Light Mode + 20 cm + kg and WeightUnit converts accurately',
    () async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);
      expect(state.themeMode, ThemeMode.light);
      expect(state.stickerDiameterCm, 20.0);
      expect(state.weightUnit, WeightUnit.kg);

      // Verify famous weight unit conversions (kg, lb, Maund, Stone, Quintal)
      expect(WeightUnit.maund.formatKg(200.0), '5.00 Maund');
      expect(WeightUnit.quintal.formatKg(250.0), '2.50 q');
      expect(WeightUnit.lb.fromKg(100.0), closeTo(220.46, 0.05));
      expect(WeightUnit.maund.toKg(5.0), closeTo(200.0, 0.01));

      await state.setWeightUnit(WeightUnit.maund);
      expect(state.formatWeight(160.0), '4.00 Maund');
    },
  );

  testWidgets(
    'Friendly KiloMoo Landing (CowScanSlider) -> About KiloMoo -> AuthScreen flow',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = AppState();
      await state.loadSettings(fetchRemote: false);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const CattleWeightApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // 1. Friendly Layman Homepage with KiloMoo branding & Real Bull Slider
      expect(
        find.text('Weigh Your Cattle From a Single Photo.'),
        findsOneWidget,
      );
      expect(find.byType(CowScanSlider), findsOneWidget);

      // 2. Navigate to About KiloMoo
      await tester.tap(find.text('About').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('About KiloMoo'), findsOneWidget);
      expect(find.text('Muhammad Talal Khan'), findsOneWidget);

      // 3. Navigate to Create Account (Get Started)
      await tester.tap(find.text('Get Started').last);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byIcon(CupertinoIcons.eye), findsNWidgets(2));
    },
  );

  testWidgets(
    'AdaptiveNavigationShell renders Sign Out, filterable Photo Queue, Weight Units, and Dark Mode',
    (tester) async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);

      tester.view.physicalSize = const Size(1360, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppleHigTheme.light(),
            darkTheme: AppleHigTheme.dark(),
            themeMode: ThemeMode.dark,
            home: const AdaptiveNavigationShell(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Sign Out'), findsOneWidget);

      // Open Weigh Cattle and verify friendly Photo Queue + Filter Pills
      await tester.tap(find.text('Weigh Cattle').first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Photo Queue (0)'), findsOneWidget);
      expect(find.textContaining('Needs Check'), findsOneWidget);

      // Open Settings and verify Famous Weight Units selector
      await tester.tap(find.text('Settings'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Maunds / Mann (40 kg)'), findsOneWidget);
      expect(find.text('Pounds (lb)'), findsOneWidget);

      // Mobile viewport (< 860 px) reflows cleanly
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Weigh'), findsOneWidget);
    },
  );
}
