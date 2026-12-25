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
import 'package:cattleweight/widgets/app_logo.dart';
import 'package:cattleweight/widgets/cattle_3d_stage.dart';
import 'package:cattleweight/widgets/cow_scan_slider.dart';
import 'package:cattleweight/widgets/weight_dialogs.dart';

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

      // Custom sticker size persists across session + can be saved & removed cleanly
      expect(state.sessionStickerCm, 20.0);
      await state.saveCustomStickerSize(14.5, applyToSession: true);
      expect(state.sessionStickerCm, 14.5);
      expect(state.savedCustomStickerSizes, contains(14.5));

      final reloaded = AppState();
      await reloaded.loadSettings(fetchRemote: false);
      expect(reloaded.savedCustomStickerSizes, contains(14.5));

      await reloaded.removeCustomStickerSize(14.5);
      expect(reloaded.savedCustomStickerSizes, isNot(contains(14.5)));

      // Verify Animal herd-tracking helpers & CSV export header
      final bull = Animal.fromJson({
        'id': 1,
        'tag': 'BULL-101',
        'breed': 'Sahiwal',
        'category': 'Bull / Steer',
        'status': 'active',
        'target_weight_kg': 400.0,
        'latest_weight_kg': 320.0,
        'starting_weight_kg': 290.0,
        'total_gain_kg': 30.0,
        'avg_daily_gain_kg': 1.0,
        'days_since_weighed': 16,
        'measurement_count': 2,
        'created_at': '2026-12-01T08:00:00Z',
      });
      expect(bull.targetProgress, closeTo(0.80, 0.001));
      expect(bull.targetReached, isFalse);
      expect(bull.needsWeighIn, isTrue);
      expect(reloaded.buildHerdCsv(), contains('Daily Gain (Maund/day)'));

      // Verify HCI weight parser accepts commas/unit text and blocks unit-mismatch typos
      final commaParsed = parseCattleWeightInput('185,5 kg', WeightUnit.kg);
      expect(commaParsed.isValid, isTrue);
      expect(commaParsed.weightKg, closeTo(185.5, 0.01));

      final maundTypo = parseCattleWeightInput('300', WeightUnit.maund);
      expect(maundTypo.isValid, isFalse);
      expect(maundTypo.error, contains('Check your unit'));

      // Verify Schaeffer Tape Measure calculator (170 cm girth x 150 cm length ≈ 400 kg)
      final tapeKg = calculateSchaefferTapeWeightKg(
        heartGirth: 170.0,
        bodyLength: 150.0,
      );
      expect(tapeKg, isNotNull);
      expect(tapeKg!, closeTo(400.0, 1.5));

      // Verify optional true-circle manual sticker state on WeighQueueItem
      final qItem = WeighQueueItem(
        id: 'q_test',
        filename: 'cow.jpg',
        imageBytes: Uint8List(4),
        stickerCm: 20.0,
        addedAt: DateTime.utc(2026, 12, 24),
      );
      expect(qItem.hasManualSticker, isFalse);
      qItem.manualCenterX = 512.0;
      qItem.manualCenterY = 380.0;
      qItem.manualRadiusPx = 42.5;
      expect(qItem.hasManualSticker, isTrue);
      expect(qItem.effectiveRadiusPx, 42.5);

      // Verify BYO Modal `?server=` URL pairing parser (query + hash fragment) & rejection of invalid schemes
      expect(
        AppState.parsePairedServerUrl(
          Uri.parse('https://kilomoo.vercel.app/?server=https%3A%2F%2Falice--kilomoo-api.modal.run%2F'),
        ),
        'https://alice--kilomoo-api.modal.run',
      );
      expect(
        AppState.parsePairedServerUrl(
          Uri.parse('https://kilomoo.vercel.app/#/?server=http://192.168.1.5:8000'),
        ),
        'http://192.168.1.5:8000',
      );
      expect(
        AppState.parsePairedServerUrl(
          Uri.parse('https://kilomoo.vercel.app/?server=javascript:alert(1)'),
        ),
        isNull,
      );

      // Verify async job status deserialization
      final runningJob = AsyncPredictJobStatus.fromJson({
        'job_id': 'job_123',
        'status': 'running',
      });
      expect(runningJob.status, 'running');
      expect(runningJob.result, isNull);
    },
  );

  testWidgets(
    'Unified Single-Page 3D Showcase -> Connect 9 Landmarks -> 3D Research Portal -> Auth flow',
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

      // 1. Sculptural 3D Bull Mesh Stage + Apple-Glass Connect 9 Landmarks & Photo Split
      expect(
        find.text('Weigh Your Cattle From a Single Photo.'),
        findsOneWidget,
      );
      expect(find.byType(Cattle3DHeroStage), findsOneWidget);
      expect(find.text('3D Surface Mesh'), findsOneWidget);
      expect(find.text('Connect 9 Landmarks'), findsOneWidget);

      await tester.ensureVisible(find.text('Connect 9 Landmarks'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.text('Connect 9 Landmarks'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Photo vs AI Split'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Photo vs AI Split'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(CowScanSlider), findsOneWidget);

      // 2. Unified Single-Page "Why KiloMoo" section & 3D Bent-Sticker simulator exist right on Home
      await tester.tap(find.text('Why KiloMoo').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(
        find.text('Why Weighing Cattle Is Hard on Most Farms'),
        findsOneWidget,
      );
      expect(find.byType(CurvedSticker3DDemo), findsOneWidget);

      // 3. Dive into separate Technical & Research Monograph via 3D Portal Transition and return
      await tester.tap(find.text('Research').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Back to 3D Showcase'), findsOneWidget);

      await tester.tap(find.text('Back to 3D Showcase'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(
        find.text('Weigh Your Cattle From a Single Photo.'),
        findsOneWidget,
      );

      // 4. Navigate to Create Account (Get Started)
      await tester.tap(find.text('Get Started').first);
      await tester.pump();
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

      // Verify My Herd management dashboard cards & HCI real-weight button
      expect(find.text('Active Herd'), findsOneWidget);
      expect(find.text('Tracked Herd Gain'), findsOneWidget);
      expect(find.text('Needs Weigh-In'), findsOneWidget);
      expect(find.text('+ Log Real Weight'), findsWidgets);
      expect(find.text('Start Tracking Your Herd'), findsOneWidget);

      // Open Weigh Cattle and verify unified intake + Photo Tips bottom sheet
      await tester.tap(find.text('Weigh Cattle').first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Choose Photos'), findsOneWidget);
      expect(find.text('Photo Tips'), findsOneWidget);
      await tester.tap(find.text('Photo Tips'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Stand in Full Open Shade'), findsOneWidget);
      Navigator.of(tester.element(find.text('Stand in Full Open Shade'))).pop();
      await tester.pump(const Duration(milliseconds: 400));

      // Open Sticker Guide and verify both Photo Sticker (Bent Rule) & Tape Measure tabs
      await tester.tap(find.text('Sticker Guide'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Reference Sticker & Photo Guide'), findsOneWidget);
      expect(
        find.text('Touch at Minimum Two Opposite Points (True Circle)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Tape Measure Method'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('How to Weigh Cattle With an Ordinary Measuring Tape'),
        findsOneWidget,
      );

      // Open Settings and verify Weight Units + progressive-disclosure Advanced Server & AI Memory
      await tester.tap(find.text('Settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Maunds / Mann (40 kg)'), findsOneWidget);
      expect(find.text('Pounds (lb)'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -450));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Advanced Server & AI Memory'), findsOneWidget);
      await tester.tap(find.text('Advanced Server & AI Memory'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('AI Model Memory Management'), findsOneWidget);
      expect(find.text('On-Demand Load & Auto-Offload'), findsOneWidget);
      expect(find.text('Keep All Models Loaded'), findsOneWidget);

      // Mobile viewport (< 860 px) reflows cleanly
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Weigh'), findsOneWidget);
    },
  );

  testWidgets(
    'Signed-in user can tap KiloMoo logo to visit Home and return via Back to Dashboard',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = AppState();
      await state.loadSettings(fetchRemote: false);
      state.setAuthenticatedForTest(
        UserProfile(
          id: 7,
          email: 'talal@kilomoo.app',
          fullName: 'Talal Khan',
          createdAt: DateTime.utc(2026, 12, 25),
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const CattleWeightApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 450));

      // Starts inside authenticated dashboard (My Herd)
      expect(find.text('My Herd'), findsWidgets);

      // Tapping KiloMoo logo in sidebar opens Home page while staying signed in
      await tester.tap(find.byType(AppLogo).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(
        find.text('Weigh Your Cattle From a Single Photo.'),
        findsOneWidget,
      );
      expect(find.text('Back to Dashboard'), findsWidgets);
      expect(state.isAuthenticated, isTrue);

      // Tapping Back to Dashboard returns directly to My Herd
      await tester.tap(find.text('Back to Dashboard').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.text('Active Herd'), findsOneWidget);
      expect(state.showPublicPages, isFalse);
    },
  );
}
