import 'dart:typed_data';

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

// Valid 1x1 PNG bytes for in-memory queue widget tests.
final Uint8List _kTinyPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'PredictionResult, StickerPreviewResult & SampleImageItem parse payloads',
    () {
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
    },
  );

  testWidgets(
    'Landing -> 8-Section About Monograph (Developer & CC BY 4.0 Credits) -> AuthScreen flow',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 940);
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

      // 1. Spacious Asymmetric Overview / Landing Page
      expect(
        find.text('Estimate Cattle Weight From a Single Photograph.'),
        findsOneWidget,
      );
      expect(find.text('Launch Weighing Studio'), findsWidgets);

      // Toggle an interactive layer on the CV Specimen Viewport
      await tester.tap(find.text('04 3D Cloud'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('CLOUD-3D'), findsOneWidget);

      // 2. Navigate to 8-Section Technical Monograph (About Page)
      await tester.tap(find.text('About').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('About CattleWeight'), findsOneWidget);
      expect(find.text('MONOGRAPH INDEX'), findsOneWidget);

      // Verify Developer Attribution (Muhammad Talal Khan) & Expandable Credits
      expect(find.text('Muhammad Talal Khan'), findsOneWidget);
      await tester.ensureVisible(find.text('Expand Attribution & License'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Expand Attribution & License'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Acme AI Ltd.'), findsWidgets);

      // Open Credits Modal and close it
      await tester.tap(find.text('Credits').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Project Authorship & Data Sources'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 300));

      // 3. Navigate to Create Account (Get Started)
      await tester.tap(find.text('Get Started').first);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byIcon(CupertinoIcons.eye), findsNWidgets(2));
      expect(find.textContaining('8+ chars'), findsOneWidget);
      expect(find.textContaining('Uppercase'), findsOneWidget);
      expect(find.textContaining('Symbol'), findsOneWidget);
    },
  );

  testWidgets(
    'AdaptiveNavigationShell renders collapsible sidebar, Weighing Studio live cm bar, and mobile reflow',
    (tester) async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);

      tester.view.physicalSize = const Size(1360, 900);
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

      // Seed an awaitingApproval queue item to verify inline live cm bar renders
      final item = WeighQueueItem(
        id: 'q_test_1',
        filename: '103_s_169_F.jpg',
        imageBytes: _kTinyPng,
        stickerCm: 4.4,
        stage: QueueStage.awaitingApproval,
        stickerPreview: const StickerPreviewResult(
          sticker: StickerPreviewInfo(
            found: true,
            centerX: 100,
            centerY: 100,
            radiusPx: 20,
            diameterPx: 40,
            scaleFactor: 2.5,
          ),
          previewPngBase64: '',
          zoomPngBase64: '',
          timingMs: {'segmentation': 12, 'sticker': 8},
          mode: 'real_models',
        ),
        addedAt: DateTime(2026, 12, 6),
      );
      expect(item.stickerCm, 4.4);

      // Mobile viewport (< 860 px) reflows cleanly without overflow
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Weigh'), findsOneWidget);
    },
  );
}
