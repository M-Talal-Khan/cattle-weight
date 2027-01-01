import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prediction.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  static const _keyServerUrl = 'server_url';
  static const _keyStickerCm = 'sticker_diameter_cm_v2';
  static const _keySavedCustomStickerSizes = 'saved_custom_sticker_sizes_v1';
  static const _keyThemeMode = 'theme_mode_v2';
  static const _keyWeightUnit = 'preferred_weight_unit';
  static const _keyModelMemoryMode = 'model_memory_mode_v1';
  static const _keyAuthToken = 'auth_token';
  static const _keyCachedUser = 'cached_user_v1';
  static const _keyLastActiveMs = 'auth_last_active_ms_v1';

  /// Automatic inactivity logout window (30 minutes). Prevents stale week-long
  /// sessions from hitting scaled-to-zero Neon / cold Modal on app re-open.
  static const Duration sessionIdleTimeout = Duration(minutes: 30);
  static const int _backendJwtLifetimeMs = 7 * 24 * 60 * 60 * 1000;
  static const int _activityPersistThrottleMs = 60 * 1000;

  @visibleForTesting
  int Function()? debugNowMsProvider;

  int _nowMs() =>
      debugNowMsProvider?.call() ?? DateTime.now().millisecondsSinceEpoch;

  int _lastActiveMs = 0;
  int _lastPersistedActiveMs = 0;
  bool _liveWatchdogEnabled = false;
  Timer? _idleWatchdogTimer;

  String _serverUrl = defaultServerUrl();
  double _stickerDiameterCm = 20.0;
  double _sessionStickerCm = 20.0;
  List<double> _savedCustomStickerSizes = [];
  ThemeMode _themeMode = ThemeMode.system;
  WeightUnit _weightUnit = WeightUnit.kg;
  ModelMemoryMode _modelMemoryMode = ModelMemoryMode.onDemand;
  ModelMemoryStatus? _memoryStatus;
  bool _memoryBusy = false;
  String? _authToken;
  UserProfile? _currentUser;
  bool _initialized = false;

  PublicRoute _publicRoute = PublicRoute.landing;
  bool _standaloneResearchView = false;
  bool _browsingPublicWhileAuthed = false;
  bool _authStartRegister = false;

  bool _isLoading = false;
  String? _loadingLabel;
  String? _errorMessage;
  String? _healthSummary;
  String _inferenceMode = 'unknown';

  PredictionResult? _lastResult;
  Uint8List? _lastOriginalBytes;
  List<Animal> _animals = [];
  List<MeasurementRecord> _recentMeasurements = [];
  List<SampleImageItem> _sampleImages = [];

  final List<WeighQueueItem> _weighQueue = [];
  final Map<String, CancelToken> _activeCancelTokens = {};
  final Set<String> _preemptedIds = {};
  String? _activeQueueItemId;
  int _queueSeq = 0;
  int _requestSeq = 0;
  bool _estimationWorkerActive = false;

  static String defaultServerUrl() {
    const definedUrl = String.fromEnvironment('API_BASE_URL');
    if (definedUrl.trim().isNotEmpty) {
      return definedUrl.trim();
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  bool get initialized => _initialized;
  bool get isAuthenticated => _authToken != null && _currentUser != null;
  bool get browsingPublicWhileAuthed => _browsingPublicWhileAuthed;
  bool get showPublicPages => !isAuthenticated || _browsingPublicWhileAuthed;
  UserProfile? get currentUser => _currentUser;
  PublicRoute get publicRoute => _publicRoute;
  bool get standaloneResearchView => _standaloneResearchView;
  bool get authStartRegister => _authStartRegister;

  String get serverUrl => _serverUrl;
  double get stickerDiameterCm => _stickerDiameterCm;
  double get sessionStickerCm => _sessionStickerCm;
  List<double> get savedCustomStickerSizes =>
      List.unmodifiable(_savedCustomStickerSizes);
  ThemeMode get themeMode => _themeMode;
  WeightUnit get weightUnit => _weightUnit;
  ModelMemoryMode get modelMemoryMode => _modelMemoryMode;
  ModelMemoryStatus? get memoryStatus => _memoryStatus;
  bool get memoryBusy => _memoryBusy;

  String formatWeight(double kg) => _weightUnit.formatKg(kg);

  bool get isLoading => _isLoading;
  String? get loadingLabel => _loadingLabel;
  String? get errorMessage => _errorMessage;
  String? get healthSummary => _healthSummary;
  String get inferenceMode => _inferenceMode;

  PredictionResult? get lastResult => _lastResult;
  Uint8List? get lastOriginalBytes => _lastOriginalBytes;
  List<Animal> get animals => _animals;
  List<MeasurementRecord> get recentMeasurements => _recentMeasurements;
  List<SampleImageItem> get sampleImages => _sampleImages;

  List<WeighQueueItem> get weighQueue => List.unmodifiable(_weighQueue);
  String? get activeQueueItemId => _activeQueueItemId;

  WeighQueueItem? get activeQueueItem {
    if (_activeQueueItemId == null) return null;
    for (final item in _weighQueue) {
      if (item.id == _activeQueueItemId) return item;
    }
    return null;
  }

  int get queueAwaitingApprovalCount =>
      _weighQueue.where((i) => i.stage == QueueStage.awaitingApproval).length;

  int get queueWaitingWorkerCount => _weighQueue
      .where((i) => i.stage == QueueStage.queuedForEstimation)
      .length;

  int get queueProcessingCount => _weighQueue
      .where(
        (i) =>
            i.stage == QueueStage.detectingSticker ||
            i.stage == QueueStage.queuedForEstimation ||
            i.stage == QueueStage.estimatingWeight,
      )
      .length;

  int get queueCompletedCount =>
      _weighQueue.where((i) => i.stage == QueueStage.completed).length;

  int get queueFailedCount =>
      _weighQueue.where((i) => i.stage == QueueStage.failed).length;

  bool get hasEstimatingQueueItem =>
      _weighQueue.any((i) => i.stage == QueueStage.estimatingWeight);

  /// Returns 1-based FIFO position (`1` = next up) for items in `queuedForEstimation`.
  int? estimationQueuePosition(String itemId) {
    var pos = 0;
    for (var i = _weighQueue.length - 1; i >= 0; i--) {
      if (_weighQueue[i].stage == QueueStage.queuedForEstimation) {
        pos += 1;
        if (_weighQueue[i].id == itemId) return pos;
      }
    }
    return null;
  }

  /// Returns the queue sorted in intuitive processing order so visual order
  /// matches execution order (`Calculating` -> `#1 Next`, `#2`... -> `Needs Check` -> `Finding` -> `Failed` -> `Done`).
  List<WeighQueueItem> get orderedWeighQueue {
    final estimating = <WeighQueueItem>[];
    final queued = <WeighQueueItem>[];
    final awaiting = <WeighQueueItem>[];
    final detecting = <WeighQueueItem>[];
    final failed = <WeighQueueItem>[];
    final completed = <WeighQueueItem>[];

    for (final item in _weighQueue) {
      switch (item.stage) {
        case QueueStage.estimatingWeight:
          estimating.add(item);
        case QueueStage.queuedForEstimation:
          break;
        case QueueStage.awaitingApproval:
          awaiting.add(item);
        case QueueStage.detectingSticker:
          detecting.add(item);
        case QueueStage.failed:
          failed.add(item);
        case QueueStage.completed:
          completed.add(item);
      }
    }
    // FIFO order for queuedForEstimation: tail of _weighQueue is #1 Next
    for (var i = _weighQueue.length - 1; i >= 0; i--) {
      if (_weighQueue[i].stage == QueueStage.queuedForEstimation) {
        queued.add(_weighQueue[i]);
      }
    }
    return [
      ...estimating,
      ...queued,
      ...awaiting,
      ...detecting,
      ...failed,
      ...completed,
    ];
  }

  static String friendlyErrorMessage(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Could not process this photo. Check the sticker size and try again.';
    }
    final cleaned = raw.replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    final lower = cleaned.toLowerCase();
    if (lower.contains('sticker') ||
        lower.contains('marker') ||
        lower.contains('circle') ||
        lower.contains('yellow')) {
      return 'Could not lock onto the yellow sticker. Make sure the sticker size below matches your photo (4.4 cm Sample vs 20.0 cm Field) and shoot in open shade.';
    }
    if (lower.contains('cow') ||
        lower.contains('cattle') ||
        lower.contains('segment') ||
        lower.contains('silhouette')) {
      return 'Could not isolate a single side-view cow. Keep the full side body in frame with no other cattle overlapping behind.';
    }
    if (lower.contains('socket') ||
        lower.contains('connection') ||
        lower.contains('abort') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('timeout') ||
        lower.contains('timed out') ||
        lower.contains('network') ||
        lower.contains('unreachable')) {
      return 'Connection paused while calculating (closing or minimizing the app interrupts the upload). Keep KiloMoo open on screen and tap Try Again.';
    }
    return cleaned;
  }

  int get totalWeighingsCount => _recentMeasurements.length;

  List<Animal> get activeHerdAnimals =>
      _animals.where((a) => a.status.isActiveInHerd).toList();

  double get totalActiveHerdWeightKg {
    return activeHerdAnimals
        .map((a) => a.latestWeightKg)
        .whereType<double>()
        .fold(0.0, (a, b) => a + b);
  }

  double? get totalHerdGainKg {
    final gains = activeHerdAnimals
        .map((a) => a.totalGainKg)
        .whereType<double>()
        .toList();
    if (gains.isEmpty) return null;
    return gains.reduce((a, b) => a + b);
  }

  double? get averageHerdDailyGainKg {
    final adgs = activeHerdAnimals
        .map((a) => a.avgDailyGainKg)
        .whereType<double>()
        .toList();
    if (adgs.isEmpty) return null;
    return adgs.reduce((a, b) => a + b) / adgs.length;
  }

  int get needsWeighInCount =>
      activeHerdAnimals.where((a) => a.needsWeighIn).length;

  int get targetReachedCount =>
      activeHerdAnimals.where((a) => a.targetReached).length;

  double? get averageHerdWeightKg {
    final activeWeights = activeHerdAnimals
        .map((a) => a.latestWeightKg)
        .whereType<double>()
        .toList();
    if (activeWeights.isNotEmpty) {
      return activeWeights.reduce((a, b) => a + b) / activeWeights.length;
    }
    final allWeights = _animals
        .map((a) => a.latestWeightKg)
        .whereType<double>()
        .toList();
    if (allWeights.isNotEmpty) {
      return allWeights.reduce((a, b) => a + b) / allWeights.length;
    }
    if (_recentMeasurements.isEmpty) return null;
    final sum = _recentMeasurements.fold<double>(
      0.0,
      (acc, m) => acc + m.effectiveKg,
    );
    return sum / _recentMeasurements.length;
  }

  static const String hostedResearchUrl = 'https://kilomoo.vercel.app/research';
  static const String hostedWebAppUrl = 'https://kilomoo.vercel.app';
  static const String _defaultApkPath = '/downloads/KiloMoo.apk';

  /// Direct URL for the standalone Android Release APK (`--dart-define=APK_DOWNLOAD_URL=...`
  /// allows switching to a GitHub Releases CDN link anytime without UI changes).
  static String get apkDownloadUrl {
    const defined = String.fromEnvironment('APK_DOWNLOAD_URL');
    final trimmed = defined.trim();
    return trimmed.isNotEmpty ? trimmed : _defaultApkPath;
  }

  String get webPairingUrl =>
      '$hostedWebAppUrl/?server=${Uri.encodeComponent(_serverUrl)}';

  /// Extracts a valid `?server=https://...` pairing URL from either top-level
  /// query params or hash-fragment query params (e.g. from a BYO Modal deploy link).
  static String? parsePairedServerUrl(Uri uri) {
    String? candidate = uri.queryParameters['server'];
    if ((candidate == null || candidate.trim().isEmpty) &&
        uri.fragment.contains('server=')) {
      final frag = uri.fragment;
      final qIdx = frag.indexOf('?');
      final parsedFrag = Uri.tryParse(qIdx >= 0 ? frag.substring(qIdx) : '?$frag');
      candidate = parsedFrag?.queryParameters['server'];
    }
    if (candidate == null) return null;
    final trimmed = candidate.trim().replaceAll(RegExp(r'/+$'), '');
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static bool _uriRequestsResearch(Uri uri) {
    final p = uri.path.toLowerCase();
    final f = uri.fragment.toLowerCase();
    final q = (uri.queryParameters['view'] ?? '').toLowerCase();
    return p.endsWith('/research') ||
        p.endsWith('/research/') ||
        f.contains('research') ||
        q == 'research';
  }

  ApiClient get _client => ApiClient(_serverUrl, bearerToken: _authToken);

  void openLanding() {
    _standaloneResearchView = false;
    _browsingPublicWhileAuthed = isAuthenticated;
    _publicRoute = PublicRoute.landing;
    _errorMessage = null;
    notifyListeners();
  }

  void openPublicAbout() {
    _standaloneResearchView = false;
    _browsingPublicWhileAuthed = isAuthenticated;
    _publicRoute = PublicRoute.about;
    _errorMessage = null;
    notifyListeners();
  }

  void openDashboard() {
    _standaloneResearchView = false;
    _browsingPublicWhileAuthed = false;
    _errorMessage = null;
    notifyListeners();
  }

  @visibleForTesting
  void setAuthenticatedForTest(
    UserProfile user, {
    String token = 'test-jwt',
  }) {
    _authToken = token;
    _currentUser = user;
    _lastActiveMs = _nowMs();
    _lastPersistedActiveMs = _lastActiveMs;
    _browsingPublicWhileAuthed = false;
    _initialized = true;
    notifyListeners();
  }

  /// Decodes a JWT payload locally (without network round-trips) and returns
  /// its `exp` timestamp in epoch milliseconds, or `null` for non-JWT tokens.
  static int? decodeJwtExpMs(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded);
      if (map is Map<String, dynamic>) {
        final exp = map['exp'];
        if (exp is num) {
          return (exp.toDouble() * 1000.0).round();
        }
      }
    } catch (_) {}
    return null;
  }

  /// Returns `true` if [token] carries a valid JWT `exp` claim that has passed,
  /// or if [savedLastActiveMs] (or estimated token issue time for legacy sessions)
  /// exceeds [sessionIdleTimeout].
  static bool isSessionTimedOut({
    required String token,
    required int? savedLastActiveMs,
    required int nowMs,
  }) {
    final expMs = decodeJwtExpMs(token);
    if (expMs != null && expMs <= nowMs) {
      return true;
    }
    if (savedLastActiveMs != null && savedLastActiveMs > 0) {
      return (nowMs - savedLastActiveMs) >= sessionIdleTimeout.inMilliseconds;
    }
    // Legacy migration: if an older 7-day token was saved before `_keyLastActiveMs`
    // existed, estimate its issue timestamp (`exp - 7 days`) so day-old stale
    // sessions also auto-logout immediately on first open!
    if (expMs != null) {
      final estimatedIssuedMs = expMs - _backendJwtLifetimeMs;
      if ((nowMs - estimatedIssuedMs) >= sessionIdleTimeout.inMilliseconds) {
        return true;
      }
    }
    return false;
  }

  /// Lightweight user-interaction heartbeat called on `onPointerDown`.
  /// Updates in-memory `_lastActiveMs` immediately (`0` UI rebuilds) and writes
  /// to `SharedPreferences` at most once per 60 seconds.
  void recordUserActivity({bool forcePersist = false}) {
    if (!isAuthenticated) return;
    final now = _nowMs();
    // Guard against mobile browser tab-freezing: if >= 30 min already passed
    // while backgrounded before this touch arrived, sign out instead of resetting!
    if (_lastActiveMs > 0 &&
        !_hasPendingQueueWork() &&
        isSessionTimedOut(
          token: _authToken!,
          savedLastActiveMs: _lastActiveMs,
          nowMs: now,
        )) {
      unawaited(signOut());
      return;
    }
    _lastActiveMs = now;
    if (forcePersist ||
        (now - _lastPersistedActiveMs) >= _activityPersistThrottleMs) {
      _lastPersistedActiveMs = now;
      unawaited(
        SharedPreferences.getInstance().then(
          (p) => p.setInt(_keyLastActiveMs, now),
        ),
      );
    }
  }

  /// Flushes the most recent recorded activity timestamp when the app/tab pauses
  /// without artificially bumping `_lastActiveMs` to the current clock.
  Future<void> flushLastActivity() async {
    if (!isAuthenticated || _lastActiveMs <= 0) return;
    if (_lastActiveMs == _lastPersistedActiveMs) return;
    _lastPersistedActiveMs = _lastActiveMs;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastActiveMs, _lastActiveMs);
  }

  /// Checks whether the signed-in session has been inactive for >= 30 minutes
  /// (or the JWT expired) and signs out cleanly unless a weighing job is active.
  Future<bool> checkSessionIdleTimeout() async {
    final token = _authToken;
    if (token == null || token.isEmpty || _currentUser == null) return false;
    if (_hasPendingQueueWork()) {
      // Never auto-logout mid-weighing while photos are awaiting confirmation or calculating!
      recordUserActivity();
      return false;
    }
    final timedOut = isSessionTimedOut(
      token: token,
      savedLastActiveMs: _lastActiveMs > 0 ? _lastActiveMs : null,
      nowMs: _nowMs(),
    );
    if (timedOut) {
      await signOut();
      return true;
    }
    return false;
  }

  void _startIdleWatchdogIfEnabled() {
    _idleWatchdogTimer?.cancel();
    if (!_liveWatchdogEnabled || !isAuthenticated) return;
    _idleWatchdogTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(checkSessionIdleTimeout()),
    );
  }

  void _stopIdleWatchdog() {
    _idleWatchdogTimer?.cancel();
    _idleWatchdogTimer = null;
  }

  Future<void> _prewarmBackendSilently() async {
    if (!_liveWatchdogEnabled) return;
    try {
      await _client.health();
    } catch (_) {}
  }

  void openResearchMonograph() {
    _standaloneResearchView = true;
    _publicRoute = PublicRoute.research;
    _errorMessage = null;
    notifyListeners();
  }

  void closeResearchMonograph() {
    _standaloneResearchView = false;
    if (_publicRoute == PublicRoute.research) {
      _publicRoute = PublicRoute.about;
    }
    notifyListeners();
  }

  void openAuth({bool register = false}) {
    _standaloneResearchView = false;
    if (isAuthenticated) {
      _browsingPublicWhileAuthed = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }
    _browsingPublicWhileAuthed = false;
    _authStartRegister = register;
    _publicRoute = PublicRoute.auth;
    _errorMessage = null;
    // Wake scaled-to-zero Neon & Modal silently in the background while the user
    // types their credentials so Sign In finishes without cold-start lag!
    unawaited(_prewarmBackendSilently());
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> loadSettings({bool fetchRemote = true}) async {
    _liveWatchdogEnabled = fetchRemote;
    final prefs = await SharedPreferences.getInstance();
    final now = _nowMs();
    final savedUrl = prefs.getString(_keyServerUrl) ?? defaultServerUrl();
    final pairedUrl = parsePairedServerUrl(Uri.base);
    _stickerDiameterCm = prefs.getDouble(_keyStickerCm) ?? 20.0;
    _sessionStickerCm = _stickerDiameterCm;
    final rawCustom = prefs.getStringList(_keySavedCustomStickerSizes) ?? [];
    _savedCustomStickerSizes = rawCustom
        .map((s) => double.tryParse(s))
        .whereType<double>()
        .where((v) => v >= 2.0 && v <= 30.0 && !_isBuiltInPreset(v))
        .map(_roundCm)
        .toSet()
        .toList();
    _weightUnit = WeightUnit.fromKey(prefs.getString(_keyWeightUnit));
    _modelMemoryMode = ModelMemoryMode.fromApi(
      prefs.getString(_keyModelMemoryMode),
    );
    _authToken = prefs.getString(_keyAuthToken);
    final savedLastActive = prefs.getInt(_keyLastActiveMs);
    if (pairedUrl != null) {
      _serverUrl = pairedUrl;
      await prefs.setString(_keyServerUrl, pairedUrl);
      if (pairedUrl != savedUrl.replaceAll(RegExp(r'/+$'), '')) {
        _authToken = null;
        _currentUser = null;
        await prefs.remove(_keyAuthToken);
        await prefs.remove(_keyCachedUser);
        await prefs.remove(_keyLastActiveMs);
        _publicRoute = PublicRoute.auth;
      }
      _healthSummary = 'Paired server: $pairedUrl';
    } else {
      _serverUrl = savedUrl;
    }
    final savedTheme = prefs.getString(_keyThemeMode) ?? 'system';
    _themeMode = switch (savedTheme) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    // Local 0 ms session-timeout check BEFORE mounting the dashboard or firing
    // any HTTP request against scaled-to-zero Neon / Modal!
    if (_authToken != null && _authToken!.isNotEmpty) {
      if (isSessionTimedOut(
        token: _authToken!,
        savedLastActiveMs: savedLastActive,
        nowMs: now,
      )) {
        _authToken = null;
        _currentUser = null;
        _lastActiveMs = 0;
        _lastPersistedActiveMs = 0;
        await prefs.remove(_keyAuthToken);
        await prefs.remove(_keyCachedUser);
        await prefs.remove(_keyLastActiveMs);
      } else {
        _lastActiveMs = now;
        _lastPersistedActiveMs = now;
        await prefs.setInt(_keyLastActiveMs, now);
      }
    }

    // Restore cached user synchronously so active signed-in visits open in 0 ms!
    if (_authToken != null && _authToken!.isNotEmpty) {
      final rawUser = prefs.getString(_keyCachedUser);
      if (rawUser != null && rawUser.isNotEmpty) {
        try {
          _currentUser = UserProfile.fromJson(
            jsonDecode(rawUser) as Map<String, dynamic>,
          );
        } catch (_) {}
      }
      _currentUser ??= UserProfile(
        id: 0,
        email: '',
        fullName: 'Account',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
      _startIdleWatchdogIfEnabled();
    }

    if (_uriRequestsResearch(Uri.base)) {
      _publicRoute = PublicRoute.research;
      _standaloneResearchView = true;
    }

    // Mark initialized IMMEDIATELY after fast local prefs read (~2 ms) — never
    // hold the UI behind a spinner waiting on remote cloud cold-start HTTP calls!
    _initialized = true;
    notifyListeners();

    if (fetchRemote && _authToken != null && _authToken!.isNotEmpty) {
      unawaited(_syncSessionInBackground(prefs));
    }
  }

  Future<void> _syncSessionInBackground(SharedPreferences prefs) async {
    try {
      final me = await _client.getMe();
      _currentUser = me;
      await prefs.setString(_keyCachedUser, jsonEncode(me.toJson()));
      notifyListeners();
      if (_modelMemoryMode != ModelMemoryMode.onDemand) {
        await _syncMemoryModeToBackend();
      }
      await refreshHerd();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        _authToken = null;
        _currentUser = null;
        await prefs.remove(_keyAuthToken);
        await prefs.remove(_keyCachedUser);
        notifyListeners();
      }
    } catch (_) {
      // Keep cached session if backend is temporarily offline on launch.
    }
  }

  bool _samplesRequested = false;

  void ensureSamplesLoaded() {
    if (_samplesRequested || _sampleImages.isNotEmpty) return;
    _samplesRequested = true;
    unawaited(refreshSamples());
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final raw = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await prefs.setString(_keyThemeMode, raw);
  }

  Future<void> setWeightUnit(WeightUnit unit) async {
    _weightUnit = unit;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyWeightUnit, unit.key);
  }

  static double _roundCm(double cm) => double.parse(cm.toStringAsFixed(1));

  static bool _isBuiltInPreset(double cm) =>
      (cm - 4.4).abs() < 0.05 || (cm - 20.0).abs() < 0.05;

  void setSessionStickerCm(double cm) {
    if (cm < 2.0 || cm > 30.0) return;
    _sessionStickerCm = _roundCm(cm);
    notifyListeners();
  }

  Future<void> saveCustomStickerSize(
    double cm, {
    bool applyToSession = true,
    bool saveAsDefault = false,
  }) async {
    if (cm < 2.0 || cm > 30.0) return;
    final rounded = _roundCm(cm);
    if (!_isBuiltInPreset(rounded)) {
      _savedCustomStickerSizes.removeWhere((v) => (v - rounded).abs() < 0.05);
      _savedCustomStickerSizes.insert(0, rounded);
      if (_savedCustomStickerSizes.length > 5) {
        _savedCustomStickerSizes = _savedCustomStickerSizes.sublist(0, 5);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _keySavedCustomStickerSizes,
        _savedCustomStickerSizes.map((v) => v.toStringAsFixed(1)).toList(),
      );
    }
    if (applyToSession) {
      _sessionStickerCm = rounded;
    }
    if (saveAsDefault) {
      _stickerDiameterCm = rounded;
      _sessionStickerCm = rounded;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_keyStickerCm, rounded);
    }
    notifyListeners();
  }

  Future<void> removeCustomStickerSize(double cm) async {
    _savedCustomStickerSizes.removeWhere((v) => (v - cm).abs() < 0.05);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _keySavedCustomStickerSizes,
      _savedCustomStickerSizes.map((v) => v.toStringAsFixed(1)).toList(),
    );
    notifyListeners();
  }

  Future<void> reapplyStickerSizeToUnconfirmed(double cm) async {
    if (cm < 2.0 || cm > 30.0) return;
    final rounded = _roundCm(cm);
    _sessionStickerCm = rounded;
    final targets = _weighQueue
        .where(
          (i) =>
              i.stage == QueueStage.awaitingApproval ||
              i.stage == QueueStage.failed,
        )
        .toList();
    for (final it in targets) {
      await updateQueueItemStickerCm(it.id, rounded);
    }
    notifyListeners();
  }

  Future<void> saveSettings({
    required String serverUrl,
    required double stickerDiameterCm,
  }) async {
    _serverUrl = serverUrl.trim();
    _stickerDiameterCm = _roundCm(stickerDiameterCm);
    _sessionStickerCm = _stickerDiameterCm;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyServerUrl, _serverUrl);
    await prefs.setDouble(_keyStickerCm, _stickerDiameterCm);
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true, 'Signing in...');
    try {
      final session = await _client.login(email: email, password: password);
      await _persistSession(session);
      await refreshHerd();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<bool> registerAccount({
    required String email,
    required String fullName,
    required String password,
  }) async {
    _setBusy(true, 'Creating account...');
    try {
      final session = await _client.register(
        email: email,
        fullName: fullName,
        password: password,
      );
      await _persistSession(session);
      await refreshHerd();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<void> signOut() async {
    _stopIdleWatchdog();
    for (final token in _activeCancelTokens.values) {
      token.cancel('Signed out');
    }
    _activeCancelTokens.clear();
    for (final item in _weighQueue) {
      item.cancelled = true;
      final reqId = item.activeRequestId;
      if (reqId != null) {
        _client.cancelPrediction(reqId);
      }
    }
    _authToken = null;
    _currentUser = null;
    _lastActiveMs = 0;
    _lastPersistedActiveMs = 0;
    _browsingPublicWhileAuthed = false;
    _publicRoute = PublicRoute.landing;
    _sessionStickerCm = _stickerDiameterCm;
    _animals = [];
    _recentMeasurements = [];
    _weighQueue.clear();
    _activeQueueItemId = null;
    _lastResult = null;
    _lastOriginalBytes = null;
    _errorMessage = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAuthToken);
    await prefs.remove(_keyCachedUser);
    await prefs.remove(_keyLastActiveMs);
    notifyListeners();
  }

  Future<void> _persistSession(AuthSession session) async {
    final now = _nowMs();
    _authToken = session.accessToken;
    _currentUser = session.user;
    _lastActiveMs = now;
    _lastPersistedActiveMs = now;
    _browsingPublicWhileAuthed = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAuthToken, session.accessToken);
    await prefs.setString(_keyCachedUser, jsonEncode(session.user.toJson()));
    await prefs.setInt(_keyLastActiveMs, now);
    _startIdleWatchdogIfEnabled();
  }

  Future<bool> testConnection() async {
    _setBusy(true, 'Checking connection...');
    try {
      final data = await _client.health();
      _inferenceMode = (data['mode'] as String?) ?? 'stub';
      final modeLabel = _inferenceMode == 'real_models'
          ? 'Trained AI Models'
          : 'Demo Stub';
      _healthSummary =
          'Connected (${data['database']}) • $modeLabel • v${data['version']}';
      await refreshMemoryStatus();
      return true;
    } catch (e) {
      _healthSummary = null;
      _errorMessage = e.toString();
      return false;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<void> refreshHerd() async {
    if (_authToken == null) return;
    try {
      final results = await Future.wait([
        _client.listAnimals(),
        _client.listMeasurements(limit: 50),
      ]);
      _animals = results[0] as List<Animal>;
      _recentMeasurements = results[1] as List<MeasurementRecord>;
      _errorMessage = null;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await signOut();
        return;
      }
    } catch (_) {
      // Keep cached list if temporarily offline.
    }
    notifyListeners();
  }

  Future<void> refreshSamples() async {
    try {
      final healthData = await _client.health();
      _inferenceMode = (healthData['mode'] as String?) ?? 'stub';
      _sampleImages = await _client.listSamples();
      await refreshMemoryStatus();
      notifyListeners();
    } catch (_) {
      // Ignore if backend is offline before login.
    }
  }

  Future<void> refreshMemoryStatus() async {
    try {
      final status = await _client.getMemoryStatus();
      _memoryStatus = status;
      _modelMemoryMode = status.memoryMode;
      notifyListeners();
    } catch (_) {
      // Ignore if backend doesn't support telemetry yet or is offline.
    }
  }

  Future<void> _syncMemoryModeToBackend() async {
    try {
      final status = await _client.setMemoryMode(_modelMemoryMode);
      _memoryStatus = status;
    } catch (_) {
      // Non-fatal if offline.
    }
  }

  Future<void> setModelMemoryMode(
    ModelMemoryMode mode, {
    bool preload = false,
  }) async {
    _modelMemoryMode = mode;
    _memoryBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyModelMemoryMode, mode.apiKey);
      if (_authToken != null) {
        _memoryStatus = await _client.setMemoryMode(mode, preload: preload);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _memoryBusy = false;
      notifyListeners();
    }
  }

  Future<void> offloadModelsNow() async {
    _memoryBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _memoryStatus = await _client.offloadModels();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _memoryBusy = false;
      notifyListeners();
    }
  }

  Future<Uint8List?> downloadSampleBytes(String filename) async {
    try {
      return await _client.fetchSampleBytes(filename);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  // -------------------------------------------------------------------------
  // Non-Blocking Multi-Cow Weighing Queue Engine
  // -------------------------------------------------------------------------

  void selectQueueItem(String? itemId) {
    _activeQueueItemId = itemId;
    _errorMessage = null;
    notifyListeners();
  }

  WeighQueueItem enqueueCow({
    required Uint8List imageBytes,
    required String filename,
    required double stickerCm,
    int? animalId,
    double? knownActualKg,
  }) {
    _queueSeq += 1;
    final item = WeighQueueItem(
      id: 'q_$_queueSeq',
      filename: filename,
      imageBytes: imageBytes,
      stickerCm: stickerCm,
      animalId: animalId,
      knownActualKg: knownActualKg,
      stage: QueueStage.detectingSticker,
      addedAt: DateTime.now(),
    );
    _weighQueue.insert(0, item);

    final cur = activeQueueItem;
    if (cur == null || cur.stage != QueueStage.awaitingApproval) {
      _activeQueueItemId = item.id;
    }
    notifyListeners();
    _runStickerPreviewForItem(item);
    return item;
  }

  Future<void> enqueueSampleCow({
    required SampleImageItem sample,
    int? animalId,
  }) async {
    final bytes = await downloadSampleBytes(sample.filename);
    if (bytes == null) return;
    enqueueCow(
      imageBytes: bytes,
      filename: sample.filename,
      stickerCm: sample.suggestedStickerCm,
      animalId: animalId,
      knownActualKg: sample.actualKg,
    );
  }

  bool _hasPendingQueueWork({String? excludingId}) {
    return _weighQueue.any(
      (i) =>
          !i.cancelled &&
          i.id != excludingId &&
          (i.stage == QueueStage.detectingSticker ||
              i.stage == QueueStage.awaitingApproval ||
              i.stage == QueueStage.queuedForEstimation ||
              i.stage == QueueStage.estimatingWeight),
    );
  }

  Future<void> _offloadIfQueueIdle() async {
    if (_modelMemoryMode != ModelMemoryMode.onDemand) return;
    if (_hasPendingQueueWork()) return;
    try {
      _memoryStatus = await _client.offloadModels();
      notifyListeners();
    } catch (_) {
      // Backend idle timer handles fallback cleanup if unreachable.
    }
  }

  Future<void> _runStickerPreviewForItem(
    WeighQueueItem item, {
    bool autoQueueEstimation = false,
  }) async {
    if (item.cancelled) return;
    item.stage = QueueStage.detectingSticker;
    item.errorMessage = null;
    _requestSeq += 1;
    final reqId = '${item.id}_sp_$_requestSeq';
    final token = CancelToken();
    item.activeRequestId = reqId;
    _activeCancelTokens[item.id] = token;
    notifyListeners();
    try {
      final preview = await _client.stickerPreview(
        imageBytes: item.imageBytes,
        filename: item.filename,
        stickerDiameterCm: item.stickerCm,
        requestId: reqId,
        holdModels: _hasPendingQueueWork(excludingId: item.id),
        cancelToken: token,
      );
      if (item.cancelled || !_weighQueue.any((q) => q.id == item.id)) return;
      item.stickerPreview = preview;
      if (autoQueueEstimation) {
        item.stage = QueueStage.queuedForEstimation;
        notifyListeners();
        _drainEstimationQueue();
        return;
      }
      item.stage = QueueStage.awaitingApproval;
      final cur = activeQueueItem;
      if (cur == null || cur.stage != QueueStage.awaitingApproval) {
        _activeQueueItemId = item.id;
      }
    } catch (e) {
      if (item.cancelled || !_weighQueue.any((q) => q.id == item.id)) return;
      item.stage = QueueStage.failed;
      item.errorMessage = e.toString();
    } finally {
      if (_activeCancelTokens[item.id] == token) {
        _activeCancelTokens.remove(item.id);
      }
      if (item.activeRequestId == reqId) {
        item.activeRequestId = null;
      }
    }
    notifyListeners();
    refreshMemoryStatus();
  }

  /// Updates the physical reference sticker diameter (`cm`) for an already-uploaded
  /// queue item in memory — recalculating scale or weight without re-uploading!
  Future<void> updateQueueItemStickerCm(
    String itemId,
    double newStickerCm, {
    bool autoRecalculateIfCompleted = true,
  }) async {
    if (newStickerCm < 2.0 || newStickerCm > 30.0) return;
    WeighQueueItem? target;
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        target = it;
        break;
      }
    }
    if (target == null) return;
    if ((target.stickerCm - newStickerCm).abs() < 0.01 &&
        target.stage != QueueStage.failed) {
      return;
    }

    final wasCompleted = target.stage == QueueStage.completed;
    target.stickerCm = newStickerCm;
    target.result = null;
    target.errorMessage = null;
    if (target.hasManualSticker && !wasCompleted) {
      target.stage = QueueStage.awaitingApproval;
      notifyListeners();
      return;
    }
    notifyListeners();

    await _runStickerPreviewForItem(
      target,
      autoQueueEstimation: wasCompleted && autoRecalculateIfCompleted,
    );
  }

  /// Sets an optional user-adjusted true geometric circle (`centerX`, `centerY`, `radiusPx`)
  /// in 1280-px inference coordinates; rescues failed sticker detections cleanly.
  void setQueueItemManualSticker(
    String itemId, {
    required double centerX,
    required double centerY,
    required double radiusPx,
  }) {
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        it.manualCenterX = centerX;
        it.manualCenterY = centerY;
        it.manualRadiusPx = radiusPx;
        it.errorMessage = null;
        if (it.stage == QueueStage.failed) {
          it.stage = QueueStage.awaitingApproval;
          _activeQueueItemId = it.id;
        }
        if (!kIsWeb) HapticFeedback.selectionClick();
        notifyListeners();
        return;
      }
    }
  }

  /// Clears manual circle override and restores automatic DIP sticker detection.
  void clearQueueItemManualSticker(String itemId) {
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        it.manualCenterX = null;
        it.manualCenterY = null;
        it.manualRadiusPx = null;
        notifyListeners();
        return;
      }
    }
  }

  /// Approves sticker detection for [itemId], places it into the sequential
  /// background estimation queue (preventing concurrent Depth Pro CPU timeouts),
  /// and auto-advances the active view to the next cow awaiting verification.
  void approveQueueItem(String itemId) {
    WeighQueueItem? target;
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        target = it;
        break;
      }
    }
    if (target == null || !target.hasUsableSticker) return;

    target.stage = QueueStage.queuedForEstimation;
    target.errorMessage = null;
    if (!kIsWeb) {
      HapticFeedback.lightImpact();
    }

    // Auto-advance screen to next cow awaiting sticker approval (or null = Add More view!)
    WeighQueueItem? nextWaiting;
    for (final it in _weighQueue) {
      if (it.id != itemId && it.stage == QueueStage.awaitingApproval) {
        nextWaiting = it;
        break;
      }
    }
    if (nextWaiting != null) {
      _activeQueueItemId = nextWaiting.id;
    } else {
      WeighQueueItem? nextDetecting;
      for (final it in _weighQueue) {
        if (it.id != itemId && it.stage == QueueStage.detectingSticker) {
          nextDetecting = it;
          break;
        }
      }
      _activeQueueItemId = nextDetecting?.id ?? target.id;
    }

    notifyListeners();
    _drainEstimationQueue();
  }

  /// Drains `queuedForEstimation` items strictly one at a time in FIFO order
  /// so waiting items never sit on open HTTP receive timers while Depth Pro runs.
  Future<void> _drainEstimationQueue() async {
    if (_estimationWorkerActive) return;
    _estimationWorkerActive = true;
    try {
      while (true) {
        WeighQueueItem? nextItem;
        // _weighQueue inserts newest at index 0, so scan from tail for FIFO order.
        for (var i = _weighQueue.length - 1; i >= 0; i--) {
          if (_weighQueue[i].stage == QueueStage.queuedForEstimation) {
            nextItem = _weighQueue[i];
            break;
          }
        }
        if (nextItem == null) break;

        nextItem.stage = QueueStage.estimatingWeight;
        nextItem.errorMessage = null;
        notifyListeners();

        await _runWeightEstimationForItem(nextItem);
      }
      await _offloadIfQueueIdle();
    } finally {
      _estimationWorkerActive = false;
    }
  }

  Future<void> _runWeightEstimationForItem(WeighQueueItem item) async {
    final cx = item.effectiveCenterX;
    final cy = item.effectiveCenterY;
    final rPx = item.effectiveRadiusPx;
    if (cx == null || cy == null || rPx == null || item.cancelled) return;

    for (var attempt = 0; attempt < 2; attempt++) {
      if (item.cancelled || !_weighQueue.any((q) => q.id == item.id)) return;
      _requestSeq += 1;
      final reqId = '${item.id}_pr_$_requestSeq';
      final token = CancelToken();
      item.activeRequestId = reqId;
      _activeCancelTokens[item.id] = token;
      try {
        PredictionResult result;
        try {
          final started = await _client.startAsyncPrediction(
            imageBytes: item.imageBytes,
            filename: item.filename,
            stickerDiameterCm: item.stickerCm,
            animalId: item.animalId,
            actualKg: item.knownActualKg,
            verifiedCenterX: cx,
            verifiedCenterY: cy,
            verifiedRadiusPx: rPx,
            requestId: reqId,
            holdModels: _hasPendingQueueWork(excludingId: item.id),
            cancelToken: token,
          );
          item.activeRequestId = started.requestId.isNotEmpty
              ? started.requestId
              : reqId;
          result = await _pollAsyncJobResult(
            jobId: started.jobId,
            item: item,
            token: token,
          );
        } on ApiException catch (e) {
          // Transparent fallback for older self-hosted servers without /predict/async
          if (e.statusCode != 404 && e.statusCode != 405) rethrow;
          result = await _client.predict(
            imageBytes: item.imageBytes,
            filename: item.filename,
            stickerDiameterCm: item.stickerCm,
            animalId: item.animalId,
            actualKg: item.knownActualKg,
            verifiedCenterX: cx,
            verifiedCenterY: cy,
            verifiedRadiusPx: rPx,
            requestId: reqId,
            holdModels: _hasPendingQueueWork(excludingId: item.id),
            cancelToken: token,
          );
        }

        if (item.cancelled || !_weighQueue.any((q) => q.id == item.id)) return;
        item.result = result;
        _preemptedIds.remove(item.id);
        item.stage = QueueStage.completed;
        item.errorMessage = null;
        _lastResult = result;
        _lastOriginalBytes = item.imageBytes;
        if (!kIsWeb) {
          HapticFeedback.mediumImpact();
        }
        await refreshHerd();
        refreshMemoryStatus();
        notifyListeners();
        return;
      } catch (e) {
        if (_preemptedIds.remove(item.id)) {
          item.stage = QueueStage.queuedForEstimation;
          item.errorMessage = null;
          notifyListeners();
          return;
        }
        final stillPresent = _weighQueue.any((q) => q.id == item.id);
        if (item.cancelled || !stillPresent) return;
        if (e is ApiException && e.code == 'CANCELLED') return;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          continue;
        }
        item.stage = QueueStage.failed;
        item.errorMessage = e.toString();
      } finally {
        if (_activeCancelTokens[item.id] == token) {
          _activeCancelTokens.remove(item.id);
        }
        if (item.activeRequestId == reqId) {
          item.activeRequestId = null;
        }
      }
    }
    refreshMemoryStatus();
    notifyListeners();
  }

  /// Polls `GET /api/v1/predict/jobs/{jobId}` with brief network-blip tolerance
  /// so locking or minimizing the mobile app mid-prediction still recovers the result.
  Future<PredictionResult> _pollAsyncJobResult({
    required String jobId,
    required WeighQueueItem item,
    required CancelToken token,
  }) async {
    var consecutiveNetErrors = 0;
    final deadline = DateTime.now().add(const Duration(minutes: 5));

    while (DateTime.now().isBefore(deadline)) {
      if (item.cancelled || token.isCancelled) {
        throw ApiException('CANCELLED', 'Prediction cancelled.');
      }
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (item.cancelled || token.isCancelled) {
        throw ApiException('CANCELLED', 'Prediction cancelled.');
      }
      try {
        final statusResp = await _client.getPredictionJobStatus(
          jobId,
          cancelToken: token,
        );
        consecutiveNetErrors = 0;
        if (statusResp.status == 'completed' && statusResp.result != null) {
          return statusResp.result!;
        }
        if (statusResp.status == 'cancelled') {
          throw ApiException(
            'CANCELLED',
            statusResp.errorMessage ?? 'Prediction cancelled.',
          );
        }
        if (statusResp.status == 'failed') {
          throw ApiException(
            statusResp.errorCode ?? 'PREDICTION_FAILED',
            statusResp.errorMessage ?? 'Weight estimation failed.',
          );
        }
      } on ApiException catch (e) {
        if (e.code == 'CANCELLED' ||
            e.code == 'PREDICTION_FAILED' ||
            e.code == 'JOB_EXPIRED' ||
            e.statusCode == 404 ||
            e.statusCode == 422) {
          rethrow;
        }
        consecutiveNetErrors += 1;
        if (consecutiveNetErrors >= 12) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 1200));
      }
    }
    throw ApiException(
      'TIMEOUT',
      'Prediction took longer than expected. Tap Try Again.',
    );
  }

  void retryQueueItem(String itemId) {
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        it.cancelled = false;
        if (!kIsWeb) {
          HapticFeedback.lightImpact();
        }
        if (it.hasUsableSticker) {
          approveQueueItem(it.id);
        } else {
          _runStickerPreviewForItem(it);
        }
        return;
      }
    }
  }

  bool canMoveQueueItemUp(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return false;
    final item = _weighQueue[idx];
    if (item.stage == QueueStage.queuedForEstimation) {
      return _weighQueue
          .skip(idx + 1)
          .any((i) => i.stage == QueueStage.queuedForEstimation);
    }
    if (item.stage == QueueStage.awaitingApproval) {
      return _weighQueue
          .take(idx)
          .any((i) => i.stage == QueueStage.awaitingApproval);
    }
    return false;
  }

  bool canMoveQueueItemDown(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return false;
    final item = _weighQueue[idx];
    if (item.stage == QueueStage.queuedForEstimation) {
      return _weighQueue
          .take(idx)
          .any((i) => i.stage == QueueStage.queuedForEstimation);
    }
    if (item.stage == QueueStage.awaitingApproval) {
      return _weighQueue
          .skip(idx + 1)
          .any((i) => i.stage == QueueStage.awaitingApproval);
    }
    return false;
  }

  bool canPreemptAndWeighNow(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return false;
    return _weighQueue[idx].stage == QueueStage.queuedForEstimation &&
        hasEstimatingQueueItem;
  }

  /// Moves a queued or awaiting item one step higher in priority.
  void moveQueueItemUp(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    final item = _weighQueue[idx];

    if (item.stage == QueueStage.queuedForEstimation) {
      for (var nextIdx = idx + 1; nextIdx < _weighQueue.length; nextIdx++) {
        if (_weighQueue[nextIdx].stage == QueueStage.queuedForEstimation) {
          _weighQueue[idx] = _weighQueue[nextIdx];
          _weighQueue[nextIdx] = item;
          if (!kIsWeb) HapticFeedback.lightImpact();
          notifyListeners();
          return;
        }
      }
    } else if (item.stage == QueueStage.awaitingApproval) {
      for (var prevIdx = idx - 1; prevIdx >= 0; prevIdx--) {
        if (_weighQueue[prevIdx].stage == QueueStage.awaitingApproval) {
          _weighQueue[idx] = _weighQueue[prevIdx];
          _weighQueue[prevIdx] = item;
          if (!kIsWeb) HapticFeedback.lightImpact();
          notifyListeners();
          return;
        }
      }
    }
  }

  /// Moves a queued or awaiting item one step lower in priority.
  void moveQueueItemDown(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    final item = _weighQueue[idx];

    if (item.stage == QueueStage.queuedForEstimation) {
      for (var prevIdx = idx - 1; prevIdx >= 0; prevIdx--) {
        if (_weighQueue[prevIdx].stage == QueueStage.queuedForEstimation) {
          _weighQueue[idx] = _weighQueue[prevIdx];
          _weighQueue[prevIdx] = item;
          if (!kIsWeb) HapticFeedback.lightImpact();
          notifyListeners();
          return;
        }
      }
    } else if (item.stage == QueueStage.awaitingApproval) {
      for (var nextIdx = idx + 1; nextIdx < _weighQueue.length; nextIdx++) {
        if (_weighQueue[nextIdx].stage == QueueStage.awaitingApproval) {
          _weighQueue[idx] = _weighQueue[nextIdx];
          _weighQueue[nextIdx] = item;
          if (!kIsWeb) HapticFeedback.lightImpact();
          notifyListeners();
          return;
        }
      }
    }
  }

  /// Jumps a `queuedForEstimation` item straight to `#1 Next` in line.
  void prioritizeQueueItemNext(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    final item = _weighQueue[idx];
    if (item.stage != QueueStage.queuedForEstimation) return;
    if (estimationQueuePosition(itemId) == 1) return;

    _weighQueue.removeAt(idx);
    _weighQueue.add(item); // Tail = #1 Next in FIFO scan!
    if (!kIsWeb) {
      HapticFeedback.mediumImpact();
    }
    notifyListeners();
  }

  /// Pushes a waiting `queuedForEstimation` cow ahead of even the currently
  /// calculating cow — pausing the in-flight cow back into `#1 Next` in line
  /// and immediately starting weight estimation on [itemId]!
  void preemptAndWeighNow(String itemId) {
    final idx = _weighQueue.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    final target = _weighQueue[idx];
    if (target.stage != QueueStage.queuedForEstimation) return;

    // 1. Move target to the very tail (highest FIFO priority)
    _weighQueue.removeAt(idx);
    _weighQueue.add(target);

    // 2. Pause any currently running item right behind target so it resumes next
    for (var i = 0; i < _weighQueue.length; i++) {
      final it = _weighQueue[i];
      if (it.id != itemId && it.stage == QueueStage.estimatingWeight) {
        _preemptedIds.add(it.id);
        it.stage = QueueStage.queuedForEstimation;
        it.errorMessage = null;
        final reqId = it.activeRequestId;
        if (reqId != null) {
          _client.cancelPrediction(reqId);
          it.activeRequestId = null;
        }
        // Place paused item right before target so it becomes #1 Next while target runs
        _weighQueue.removeAt(i);
        _weighQueue.insert(_weighQueue.length - 1, it);
        _activeCancelTokens.remove(it.id)?.cancel('Preempted');
        break;
      }
    }

    _activeQueueItemId = target.id;
    if (!kIsWeb) {
      HapticFeedback.mediumImpact();
    }
    notifyListeners();
    _drainEstimationQueue();
  }

  /// Approves all items currently waiting for sticker confirmation in one tap.
  void approveAllAwaitingQueueItems() {
    var changed = false;
    for (final it in _weighQueue) {
      if (it.stage == QueueStage.awaitingApproval && it.hasUsableSticker) {
        it.stage = QueueStage.queuedForEstimation;
        it.errorMessage = null;
        changed = true;
      }
    }
    if (!changed) return;
    if (!kIsWeb) {
      HapticFeedback.mediumImpact();
    }
    final cur = activeQueueItem;
    if (cur != null && cur.stage == QueueStage.queuedForEstimation) {
      _activeQueueItemId = null;
    }
    notifyListeners();
    _drainEstimationQueue();
  }

  /// Retries all failed items in the queue in one tap.
  void retryAllFailedQueueItems() {
    final failedIds = _weighQueue
        .where((i) => i.stage == QueueStage.failed)
        .map((i) => i.id)
        .toList();
    if (failedIds.isEmpty) return;
    for (final id in failedIds) {
      retryQueueItem(id);
    }
  }

  /// Updates the linked animal ear-tag profile for a pending queue item.
  void setQueueItemAnimal(String itemId, int? animalId) {
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        it.animalId = animalId;
        notifyListeners();
        return;
      }
    }
  }

  void cancelQueueItem(String itemId) {
    for (final it in _weighQueue) {
      if (it.id == itemId) {
        it.cancelled = true;
        final reqId = it.activeRequestId;
        if (reqId != null) {
          _client.cancelPrediction(reqId);
          it.activeRequestId = null;
        }
        _activeCancelTokens.remove(itemId)?.cancel('Cancelled by user');
        break;
      }
    }
    removeQueueItem(itemId);
  }

  void removeQueueItem(String itemId) {
    for (final it in _weighQueue) {
      if (it.id == itemId && !it.cancelled) {
        it.cancelled = true;
        final reqId = it.activeRequestId;
        if (reqId != null) {
          _client.cancelPrediction(reqId);
          it.activeRequestId = null;
        }
        _activeCancelTokens.remove(itemId)?.cancel('Removed from queue');
        break;
      }
    }
    _weighQueue.removeWhere((i) => i.id == itemId);
    if (_activeQueueItemId == itemId) {
      WeighQueueItem? next;
      for (final it in _weighQueue) {
        if (it.stage == QueueStage.awaitingApproval) {
          next = it;
          break;
        }
      }
      _activeQueueItemId = next?.id;
    }
    notifyListeners();
    _offloadIfQueueIdle();
  }

  void clearCompletedQueue() {
    _weighQueue.removeWhere((i) => i.stage == QueueStage.completed);
    if (_activeQueueItemId != null && activeQueueItem == null) {
      _activeQueueItemId = null;
    }
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Animals & Measurements
  // -------------------------------------------------------------------------

  Future<Animal?> createAnimal({
    required String tag,
    String? breed,
    String? category,
    AnimalStatus status = AnimalStatus.active,
    double? targetWeightKg,
    String? notes,
  }) async {
    _setBusy(true, 'Adding animal...');
    try {
      final created = await _client.createAnimal(
        tag: tag,
        breed: breed,
        category: category,
        status: status,
        targetWeightKg: targetWeightKg,
        notes: notes,
      );
      await refreshHerd();
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<Animal?> updateAnimal({
    required int animalId,
    required Map<String, dynamic> payload,
  }) async {
    _setBusy(true, 'Updating animal...');
    try {
      final updated = await _client.updateAnimal(
        animalId: animalId,
        payload: payload,
      );
      await refreshHerd();
      return updated;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<bool> deleteAnimal(
    int animalId, {
    bool deleteMeasurements = false,
  }) async {
    _setBusy(true, 'Removing animal...');
    try {
      await _client.deleteAnimal(
        animalId,
        deleteMeasurements: deleteMeasurements,
      );
      await refreshHerd();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<Animal?> fetchAnimalDetail(int animalId) async {
    try {
      return await _client.getAnimal(animalId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<MeasurementRecord?> addManualMeasurement({
    int? animalId,
    required double weightKg,
    String? notes,
    DateTime? recordedAt,
  }) async {
    _setBusy(true, 'Logging real weight...');
    try {
      final created = animalId != null
          ? await _client.createManualMeasurement(
              animalId: animalId,
              weightKg: weightKg,
              notes: notes,
              recordedAt: recordedAt,
            )
          : await _client.createStandaloneManualMeasurement(
              animalId: null,
              weightKg: weightKg,
              notes: notes,
              recordedAt: recordedAt,
            );
      await refreshHerd();
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<MeasurementRecord?> saveActualWeight({
    required int measurementId,
    required double actualKg,
  }) async {
    return updateMeasurementRecord(
      measurementId: measurementId,
      payload: {'actual_kg': actualKg},
    );
  }

  Future<MeasurementRecord?> updateMeasurementRecord({
    required int measurementId,
    required Map<String, dynamic> payload,
  }) async {
    _setBusy(true, 'Updating record...');
    try {
      final updated = await _client.updateMeasurement(
        measurementId: measurementId,
        payload: payload,
      );
      await refreshHerd();
      return updated;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<bool> deleteMeasurementRecord(int measurementId) async {
    _setBusy(true, 'Deleting record...');
    try {
      await _client.deleteMeasurement(measurementId);
      await refreshHerd();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setBusy(false, null);
    }
  }

  Future<Uint8List?> fetchMeasurementImage(int measurementId) async {
    try {
      return await _client.fetchMeasurementImageBytes(measurementId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  String buildHerdCsv() {
    String esc(String? raw) {
      if (raw == null || raw.isEmpty) return '';
      if (raw.contains(',') || raw.contains('"') || raw.contains('\n')) {
        return '"${raw.replaceAll('"', '""')}"';
      }
      return raw;
    }

    String fmtNum(double? kg, {bool perDay = false}) {
      if (kg == null) return '';
      final val = _weightUnit.fromKg(kg);
      final dec = perDay ? (_weightUnit.decimals + 1) : _weightUnit.decimals;
      return val.toStringAsFixed(dec);
    }

    final u = _weightUnit.symbol;
    final buf = StringBuffer()
      ..writeln(
        'Ear Tag,Status,Category,Breed,Latest Weight ($u),Starting Weight ($u),'
        'Total Gain ($u),Daily Gain ($u/day),Target Weight ($u),Weighings,Last Weighed,Notes',
      );
    for (final a in _animals) {
      final lastDate = a.latestMeasuredAt != null
          ? a.latestMeasuredAt!.toLocal().toIso8601String().split('T').first
          : '';
      buf.writeln([
        esc(a.tag),
        esc(a.status.label),
        esc(a.category),
        esc(a.breed),
        fmtNum(a.latestWeightKg),
        fmtNum(a.startingWeightKg),
        fmtNum(a.totalGainKg),
        fmtNum(a.avgDailyGainKg, perDay: true),
        fmtNum(a.targetWeightKg),
        '${a.measurementCount}',
        lastDate,
        esc(a.notes),
      ].join(','));
    }
    return buf.toString();
  }

  void _setBusy(bool busy, String? label) {
    _isLoading = busy;
    _loadingLabel = label;
    if (busy) _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopIdleWatchdog();
    super.dispose();
  }
}
