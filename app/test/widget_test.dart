import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cattleweight/main.dart';
import 'package:cattleweight/models/prediction.dart';
import 'package:cattleweight/state/app_state.dart';
import 'package:cattleweight/theme/apple_hig.dart';
import 'package:cattleweight/utils/apk_downloader.dart';
import 'package:cattleweight/widgets/cattle_3d_stage.dart';
import 'package:cattleweight/widgets/cow_scan_slider.dart';
import 'package:cattleweight/widgets/hero_bull_3d_data.dart';
import 'package:cattleweight/widgets/manual_sticker_editor.dart';
import 'package:cattleweight/widgets/weight_dialogs.dart';

Future<void> _pumpDeferred(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(() async {
    await preloadDeferredRoutesForTest();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'AppState defaults to System Theme + 20 cm + kg and WeightUnit converts accurately',
    () async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);
      expect(state.themeMode, ThemeMode.system);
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
    'Antigravity Opening Hero -> 3D Mesh / 3D Dots / Photo Split -> Clickable 4-Step Stack -> Research -> Auth',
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
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Plain, clean, classy Antigravity opening text fold
      expect(
        find.text('Weigh Your Cattle\nFrom a Single Photo.'),
        findsOneWidget,
      );
      expect(find.text('Explore 3D Model'), findsOneWidget);

      // Scroll down to 3D Cattle Stage via 'Explore 3D Model'
      await tester.tap(find.text('Explore 3D Model'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.byType(Cattle3DHeroStage), findsOneWidget);
      expect(find.text('3D Mesh'), findsOneWidget);
      expect(find.text('3D Dots'), findsOneWidget);
      expect(find.text('Photo Split'), findsOneWidget);

      // Switch to 3D Dots mode, toggle 9 Landmarks, then switch to Photo Split
      await tester.ensureVisible(find.text('3D Dots'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('3D Dots'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('1,468'), findsWidgets);

      await tester.ensureVisible(find.text('Connect 9 Landmarks'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Connect 9 Landmarks'));
      await tester.pump(const Duration(milliseconds: 280));

      await tester.ensureVisible(find.text('Photo Split'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Photo Split'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(CowScanSlider), findsOneWidget);

      // 2. Test HCI-clickable 4-step 3D stack & 3D Bent-Sticker simulator
      await tester.ensureVisible(find.text('Body Silhouette'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Body Silhouette'));
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        find.text('Snap one side photo — YOLOv8 isolates the body'),
        findsOneWidget,
      );
      expect(find.byType(CurvedSticker3DDemo), findsOneWidget);

      // 3. Zero-glitch transition to Technical & Research Monograph and return
      await tester.tap(find.text('Research').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Back to 3D Showcase'), findsOneWidget);
      expect(find.byType(CurvedSticker3DDemo), findsOneWidget);

      await tester.tap(find.text('Back to 3D Showcase'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Weigh Your Cattle\nFrom a Single Photo.'),
        findsOneWidget,
      );

      // 4. Navigate to Create Account (Get Started)
      await tester.tap(find.text('Get Started').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byIcon(CupertinoIcons.eye), findsNWidgets(2));
    },
  );

  testWidgets(
    'AdaptiveNavigationShell renders Home Page, Sign Out, Photo Queue, Weight Units, and Dark Mode',
    (tester) async {
      final state = AppState();
      await state.loadSettings(fetchRemote: false);
      await state.setThemeMode(ThemeMode.dark);
      state.setAuthenticatedForTest(
        UserProfile(
          id: 7,
          email: 'talal@kilomoo.app',
          fullName: 'Talal Khan',
          createdAt: DateTime.utc(2026, 12, 25),
        ),
      );

      tester.view.physicalSize = const Size(1360, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const CattleWeightApp(),
        ),
      );
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));

      // Explicit HCI-discoverable Home Page nav item + Sign Out
      expect(find.text('Home Page'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      // Verify My Herd management dashboard cards & HCI real-weight button
      expect(find.text('Active Herd'), findsOneWidget);
      expect(find.text('Tracked Herd Gain'), findsOneWidget);
      expect(find.text('Needs Weigh-In'), findsOneWidget);
      expect(find.text('+ Log Real Weight'), findsWidgets);
      expect(find.text('Start Tracking Your Herd'), findsOneWidget);

      // Open Weigh Cattle and verify unified intake + Photo Tips bottom sheet
      await tester.tap(find.text('Weigh Cattle').first);
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Choose Photos'), findsOneWidget);
      expect(find.text('Photo Tips'), findsOneWidget);
      await tester.tap(find.text('Photo Tips'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Stand in Full Open Shade'), findsOneWidget);
      Navigator.of(tester.element(find.text('Stand in Full Open Shade'))).pop();
      await tester.pump(const Duration(milliseconds: 400));

      // Open Sticker Guide and verify both Photo Sticker (Bent Rule) & Tape Measure tabs
      await tester.tap(find.text('Sticker Guide'));
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));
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
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));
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

      // Mobile viewport (< 860 px) reflows cleanly with discoverable Home pill
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Weigh'), findsOneWidget);
    },
  );

  testWidgets(
    'Signed-in user can tap Home Page in sidebar and return via floating bottom-right Back to Dashboard pill',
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
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));

      // Starts inside authenticated dashboard (My Herd) with explicit Home Page button
      expect(find.text('My Herd'), findsWidgets);
      expect(find.text('Home Page'), findsOneWidget);

      // Tapping explicit Home Page button opens Home showcase while keeping Home buttons unmutated
      await tester.tap(find.text('Home Page'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.text('Weigh Your Cattle\nFrom a Single Photo.'),
        findsOneWidget,
      );
      expect(find.text('Start Weighing Now'), findsWidgets);
      // Exactly ONE floating bottom-right Back to Dashboard pill (not duplicated across Home page!)
      expect(find.text('Back to Dashboard'), findsOneWidget);
      expect(state.isAuthenticated, isTrue);

      // Tapping floating bottom-right Back to Dashboard returns directly to My Herd
      await tester.tap(find.text('Back to Dashboard'));
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Active Herd'), findsOneWidget);
      expect(state.showPublicPages, isFalse);
    },
  );

  testWidgets(
    'ManualStickerEditorDialog renders accuracy warning, 1x-14x zoom controls, and mobile layout cleanly',
    (tester) async {
      // Valid 1x1 RGBA PNG for ui.decodeImageFromList in test bindings
      final tinyPng = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      );
      final qItem = WeighQueueItem(
        id: 'q_zoom_test',
        filename: 'bull.jpg',
        imageBytes: tinyPng,
        stickerCm: 20.0,
        addedAt: DateTime.utc(2026, 12, 26),
        stickerPreview: const StickerPreviewResult(
          sticker: StickerPreviewInfo(
            found: true,
            centerX: 0.5,
            centerY: 0.5,
            radiusPx: 18.0,
            diameterPx: 36.0,
            scaleFactor: 0.555,
          ),
          previewPngBase64: '',
          zoomPngBase64: '',
          timingMs: {'sticker': 85},
          mode: 'real_models',
        ),
      );

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      ManualStickerCoords? applied;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppleHigTheme.light(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    applied = await showManualStickerCircleDialog(
                      ctx,
                      item: qItem,
                    );
                  },
                  child: const Text('Open Editor'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        await tester.tap(find.text('Open Editor'));
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pumpAndSettle();

      // 1. Accuracy caution warning is visible right at the top
      expect(
        find.textContaining(
          'Only use this if the auto-detected circle is obviously too small, too large',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Use Auto'), findsOneWidget);

      // 2. Zoom controls (Fit 1x, Sticker 5x, Close 10x, Move Circle, Pan Photo) work on mobile without overflow
      expect(find.text('Fit 1×'), findsOneWidget);
      expect(find.text('Sticker 5×'), findsOneWidget);
      expect(find.text('Close 10×'), findsOneWidget);
      expect(find.text('Move Circle'), findsOneWidget);
      expect(find.text('Pan Photo'), findsOneWidget);

      await tester.ensureVisible(find.text('Close 10×'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Close 10×'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('10.0×'), findsOneWidget);

      await tester.ensureVisible(find.text('Fit 1×'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Fit 1×'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('1.0×'), findsOneWidget);

      await tester.ensureVisible(find.textContaining('Apply'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.textContaining('Apply'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      expect(applied, isNotNull);
    },
  );

  testWidgets(
    '3D bull 9-keypoint anatomical alignment & Web-only Android APK download button',
    (tester) async {
      // 1. Verify all 9 canonical YOLOv8s-pose keypoints & 5 biometric vectors on 3D bull
      const kps = HeroBull3DData.keypoints;
      expect(
        kps.keys.toSet(),
        equals({
          'withers',
          'pin_bone',
          'shoulder_bone',
          'front_girth_top',
          'front_girth_bottom',
          'rear_girth_top',
          'rear_girth_bottom',
          'height_top',
          'height_bottom',
        }),
      );
      // pin_bone sits on lateral upper pelvic haunch (never on midline hanging tail!)
      final pin = kps['pin_bone']!;
      expect(pin[0], lessThanOrEqualTo(0.96));
      expect(pin[1], lessThanOrEqualTo(-0.25));
      expect(pin[2], greaterThanOrEqualTo(0.13));

      // Girth & sacral-height chords are strictly vertical (dx == 0)
      expect(
        (kps['front_girth_top']![0] - kps['front_girth_bottom']![0]).abs(),
        lessThan(1e-4),
      );
      expect(
        (kps['rear_girth_top']![0] - kps['rear_girth_bottom']![0]).abs(),
        lessThan(1e-4),
      );
      expect(
        (kps['height_top']![0] - kps['height_bottom']![0]).abs(),
        lessThan(1e-4),
      );
      expect(HeroBull3DData.landmarkEdges.length, 5);

      // 2. Native Android default (kIsWeb == false): APK download button is hidden
      tester.view.physicalSize = const Size(1400, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(() {
        debugForceShowApkDownload = false;
        debugOnApkDownloadTriggered = null;
      });

      debugForceShowApkDownload = false;
      final nativeState = AppState();
      await nativeState.loadSettings(fetchRemote: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: nativeState,
          child: const CattleWeightApp(),
        ),
      );
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Download Android APK'), findsNothing);

      // 3. Web mode: APK download button renders in bottom CTA & footer and triggers download
      String? downloadedUrl;
      debugForceShowApkDownload = true;
      debugOnApkDownloadTriggered = (url) => downloadedUrl = url;

      final webState = AppState();
      await webState.loadSettings(fetchRemote: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: webState,
          child: const CattleWeightApp(),
        ),
      );
      await _pumpDeferred(tester);
      await tester.pump(const Duration(milliseconds: 250));

      final apkButtons = find.text('Download Android APK');
      expect(apkButtons, findsNWidgets(2));

      await tester.ensureVisible(apkButtons.first);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(apkButtons.first);
      await tester.pump(const Duration(milliseconds: 200));

      expect(downloadedUrl, '/downloads/KiloMoo.apk');
      expect(
        find.textContaining('Downloading KiloMoo.apk'),
        findsOneWidget,
      );
    },
  );

  test(
    'Session auto-logs out after 30 minutes of inactivity (on cold open and after background freeze)',
    () async {
      var fakeNow = DateTime.utc(2027, 1, 1, 12, 0).millisecondsSinceEpoch;

      // 1. Cold open within 10 minutes (< 30 min) keeps cached session alive
      SharedPreferences.setMockInitialValues({
        'auth_token': 'valid-session-token',
        'cached_user_v1': jsonEncode({
          'id': 7,
          'email': 'talal@kilomoo.app',
          'full_name': 'Talal Khan',
          'created_at': '2026-12-25T00:00:00Z',
        }),
        'auth_last_active_ms_v1': fakeNow - const Duration(minutes: 10).inMilliseconds,
      });
      final activeState = AppState()..debugNowMsProvider = () => fakeNow;
      await activeState.loadSettings(fetchRemote: false);
      expect(activeState.isAuthenticated, isTrue);

      // 2. Simulating a 31-minute mobile browser background freeze logs out on next check or tap
      fakeNow += const Duration(minutes: 31).inMilliseconds;
      activeState.recordUserActivity();
      await Future<void>.delayed(Duration.zero);
      expect(activeState.isAuthenticated, isFalse);

      // 3. Cold open after 45 minutes (>= 30 min) immediately clears session in 0 ms
      SharedPreferences.setMockInitialValues({
        'auth_token': 'stale-session-token',
        'cached_user_v1': jsonEncode({
          'id': 7,
          'email': 'talal@kilomoo.app',
          'full_name': 'Talal Khan',
          'created_at': '2026-12-25T00:00:00Z',
        }),
        'auth_last_active_ms_v1': fakeNow - const Duration(minutes: 45).inMilliseconds,
      });
      final coldExpiredState = AppState()..debugNowMsProvider = () => fakeNow;
      await coldExpiredState.loadSettings(fetchRemote: false);
      expect(coldExpiredState.isAuthenticated, isFalse);

      // 4. Legacy 7-day JWT without saved last_active_ms issued 2 hours ago also expires on open
      final twoHoursAgoSec =
          (fakeNow - const Duration(hours: 2).inMilliseconds) ~/ 1000;
      final legacyExpSec = twoHoursAgoSec + 7 * 24 * 3600;
      final headerB64 = base64Url.encode(utf8.encode('{"alg":"HS256"}'));
      final payloadB64 = base64Url.encode(
        utf8.encode('{"sub":"7","exp":$legacyExpSec}'),
      );
      final legacyJwt = '$headerB64.$payloadB64.sig';
      SharedPreferences.setMockInitialValues({
        'auth_token': legacyJwt,
      });
      final legacyState = AppState()..debugNowMsProvider = () => fakeNow;
      await legacyState.loadSettings(fetchRemote: false);
      expect(legacyState.isAuthenticated, isFalse);
    },
  );
}
