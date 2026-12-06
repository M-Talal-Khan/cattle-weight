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
    'AppState defaults to Light Mode + 20.0 cm and models parse payloads',
    () async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);
      expect(state.themeMode, ThemeMode.light);
      expect(state.stickerDiameterCm, 20.0);

      final prev = StickerPreviewResult.fromJson({
        'sticker': {
          'found': true,
          'center_x': 312.4,
          'center_y': 205.8,
          'radius_px': 34.5,
          'diameter_px': 69.0,
          'scale_factor': 3.2,
        },
        'preview_png_base64': '',
        'zoom_png_base64': '',
        'timing_ms': {'segmentation': 18, 'sticker': 11},
        'mode': 'real_models',
      });
      expect(prev.sticker.found, isTrue);

      final parsed = PredictionResult.fromJson({
        'measurement_id': 1,
        'animal_id': 2,
        'weight_kg': 268.4,
        'sticker': {'found': true, 'radius_px': 30.0, 'scale_factor': 4.55},
        'measurements_cm': {
          'heart_girth': 148.2,
          'body_length': 128.5,
          'withers_height': 112.0,
          'hip_height': 115.3,
        },
        'overlay_png_base64': '',
        'timing_ms': {'sticker': 10, 'segmentation': 20},
        'model_version': 'lasso_b3_v1',
      });
      expect(parsed.weightKg, 268.4);
      expect(parsed.totalLatencyMs, 30);
    },
  );

  testWidgets(
    'Light Mode Landing (CowScanSlider) -> 8-Section About Monograph -> AuthScreen flow',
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

      // 1. Spacious Light Mode Landing Page with CowScanSlider
      expect(
        find.text('Estimate Cattle Weight From a Single Photograph.'),
        findsOneWidget,
      );
      expect(find.byType(CowScanSlider), findsOneWidget);

      // 2. Navigate to 8-Section About Monograph (centered top index ribbon)
      await tester.tap(find.text('About').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('About CattleWeight'), findsOneWidget);
      expect(find.text('MONOGRAPH INDEX'), findsOneWidget);
      expect(find.text('Muhammad Talal Khan'), findsOneWidget);

      await tester.ensureVisible(find.text('Expand Attribution & License'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Expand Attribution & License'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Acme AI Ltd.'), findsWidgets);

      // 3. Navigate to Create Account (Get Started)
      await tester.tap(find.text('Get Started').first);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byIcon(CupertinoIcons.eye), findsNWidgets(2));
      expect(find.textContaining('8+ chars'), findsOneWidget);
    },
  );

  testWidgets(
    'AdaptiveNavigationShell renders left Sign Out button, bounded Live Queue, and 20 cm Sticker Guide',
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
            themeMode: ThemeMode.light,
            home: const AdaptiveNavigationShell(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Verify left-sidebar Sign Out button is visible directly
      expect(find.text('Sign Out'), findsOneWidget);

      // Open Sticker Guide and verify 20.0 cm target diameter
      await tester.tap(find.text('Sticker Guide'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('20.0'), findsOneWidget);

      // Open Weighing Studio and verify Live Queue Bento Rail
      await tester.tap(find.text('Weigh Cattle').first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Live Queue'), findsOneWidget);

      // Mobile viewport (< 860 px) reflows cleanly
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Weigh'), findsOneWidget);
    },
  );
}
