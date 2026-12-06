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

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  test('PredictionResult, StickerPreviewResult & SampleImageItem parse payloads', () {
    final prevJson = <String, dynamic>{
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
    };
    final prev = StickerPreviewResult.fromJson(prevJson);
    expect(prev.sticker.found, isTrue);
    expect(prev.sticker.diameterPx, 69.0);

    final sample = SampleImageItem.fromJson({
      'filename': '103_s_169_F.jpg',
      'label': 'Dataset Cow #103 (169 kg actual)',
      'suggested_sticker_cm': 4.4,
      'actual_kg': 169.0,
    });
    expect(sample.actualKg, 169.0);

    final predJson = <String, dynamic>{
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
    };
    final parsed = PredictionResult.fromJson(predJson);
    expect(parsed.weightKg, 268.4);
    expect(parsed.totalLatencyMs, 30);
  });

  testWidgets(
    'Landing -> About -> AuthScreen flow renders Bento grid, eye toggle, and strength meter',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 920);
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

      // Starts on Public Bento Landing Page
      expect(
        find.text('Estimate Cattle Weight From a Single Photograph.'),
        findsOneWidget,
      );

      // Navigate to Public About Page
      await tester.tap(find.text('About').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('About CattleWeight'), findsOneWidget);

      // Navigate to Get Started (Create Account)
      await tester.tap(find.text('Get Started').last);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byIcon(CupertinoIcons.eye), findsNWidgets(2));
      expect(find.textContaining('8+ chars'), findsOneWidget);
      expect(find.textContaining('Uppercase'), findsOneWidget);
      expect(find.textContaining('Symbol'), findsOneWidget);
    },
  );

  testWidgets(
    'AdaptiveNavigationShell renders collapsible sidebar, Weigh Queue, About, and mobile tabs',
    (tester) async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);

      tester.view.physicalSize = const Size(1280, 900);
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

      expect(find.text('Herd Overview'), findsWidgets);
      expect(find.text('About'), findsOneWidget);

      // Open Weighing Studio and verify Live Queue Bento Rail
      await tester.tap(find.text('Weigh Cattle').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Live Queue'), findsOneWidget);

      // Mobile viewport (< 860 px)
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Weigh'), findsOneWidget);
    },
  );
}
