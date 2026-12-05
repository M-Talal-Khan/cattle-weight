import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cattleweight/main.dart';
import 'package:cattleweight/models/prediction.dart';
import 'package:cattleweight/state/app_state.dart';
import 'package:cattleweight/theme/apple_hig.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PredictionResult & StickerPreviewResult parse backend payloads', () {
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
    expect(prev.mode, 'real_models');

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
    expect(parsed.measurementsCm.heartGirth, 148.2);
  });

  testWidgets('Unauthenticated app launches onto Apple HIG AuthScreen', (
    tester,
  ) async {
    final state = AppState();
    await state.loadSettings();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const CattleWeightApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CattleWeight'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
  });

  testWidgets('AdaptiveNavigationShell renders desktop sidebar and mobile tabs', (
    tester,
  ) async {
    final state = AppState();
    await state.loadSettings();

    // 1. Desktop / Laptop Web viewport (>= 820 px)
    tester.view.physicalSize = const Size(1200, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppleHigTheme.light(),
          home: const AdaptiveNavigationShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Herd Overview'), findsWidgets);
    expect(find.text('Sticker Guide'), findsOneWidget);

    await tester.tap(find.text('Sticker Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Reference Sticker Guide'), findsOneWidget);

    // 2. Mobile viewport (< 820 px)
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('Weigh'), findsOneWidget);
  });
}
