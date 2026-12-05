import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prediction.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  static const _keyServerUrl = 'server_url';
  static const _keyStickerCm = 'sticker_diameter_cm';
  static const _keyThemeMode = 'theme_mode';
  static const _keyAuthToken = 'auth_token';

  String _serverUrl = defaultServerUrl();
  double _stickerDiameterCm = 10.0;
  ThemeMode _themeMode = ThemeMode.light;
  String? _authToken;
  UserProfile? _currentUser;
  bool _initialized = false;

  bool _isLoading = false;
  String? _loadingLabel;
  String? _errorMessage;
  String? _healthSummary;
  String _inferenceMode = 'unknown';

  PredictionResult? _lastResult;
  Uint8List? _lastOriginalBytes;
  List<Animal> _animals = [];
  List<MeasurementRecord> _recentMeasurements = [];

  static String defaultServerUrl() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  bool get initialized => _initialized;
  bool get isAuthenticated => _authToken != null && _currentUser != null;
  UserProfile? get currentUser => _currentUser;
  String get serverUrl => _serverUrl;
  double get stickerDiameterCm => _stickerDiameterCm;
  ThemeMode get themeMode => _themeMode;

  bool get isLoading => _isLoading;
  String? get loadingLabel => _loadingLabel;
  String? get errorMessage => _errorMessage;
  String? get healthSummary => _healthSummary;
  String get inferenceMode => _inferenceMode;

  PredictionResult? get lastResult => _lastResult;
  Uint8List? get lastOriginalBytes => _lastOriginalBytes;
  List<Animal> get animals => _animals;
  List<MeasurementRecord> get recentMeasurements => _recentMeasurements;

  int get totalWeighingsCount => _recentMeasurements.length;

  double? get averageHerdWeightKg {
    final weights = _animals
        .map((a) => a.latestWeightKg)
        .whereType<double>()
        .toList();
    if (weights.isEmpty) {
      if (_recentMeasurements.isEmpty) return null;
      final sum = _recentMeasurements.fold<double>(
        0.0,
        (acc, m) => acc + m.predictedKg,
      );
      return sum / _recentMeasurements.length;
    }
    return weights.reduce((a, b) => a + b) / weights.length;
  }

  ApiClient get _client => ApiClient(_serverUrl, bearerToken: _authToken);

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString(_keyServerUrl) ?? defaultServerUrl();
    _stickerDiameterCm = prefs.getDouble(_keyStickerCm) ?? 10.0;
    _authToken = prefs.getString(_keyAuthToken);
    final savedTheme = prefs.getString(_keyThemeMode) ?? 'light';
    _themeMode = switch (savedTheme) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };

    if (_authToken != null && _authToken!.isNotEmpty) {
      try {
        _currentUser = await _client.getMe();
        await refreshHerd();
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          _authToken = null;
          _currentUser = null;
          await prefs.remove(_keyAuthToken);
        }
      } catch (_) {
        // Keep token if backend is temporarily offline on launch.
      }
    }
    _initialized = true;
    notifyListeners();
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

  Future<void> saveSettings({
    required String serverUrl,
    required double stickerDiameterCm,
  }) async {
    _serverUrl = serverUrl.trim();
    _stickerDiameterCm = stickerDiameterCm;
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
    _authToken = null;
    _currentUser = null;
    _animals = [];
    _recentMeasurements = [];
    _lastResult = null;
    _lastOriginalBytes = null;
    _errorMessage = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAuthToken);
    notifyListeners();
  }

  Future<void> _persistSession(AuthSession session) async {
    _authToken = session.accessToken;
    _currentUser = session.user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAuthToken, session.accessToken);
  }

  Future<bool> testConnection() async {
    _setBusy(true, 'Checking connection...');
    try {
      final data = await _client.health();
      _inferenceMode = (data['mode'] as String?) ?? 'stub';
      final modeLabel =
          _inferenceMode == 'real_models' ? 'Trained AI Models' : 'Demo Stub';
      _healthSummary =
          'Connected (${data['database']}) • $modeLabel • v${data['version']}';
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

  Future<Animal?> createAnimal({required String tag, String? breed}) async {
    _setBusy(true, 'Adding animal...');
    try {
      final created = await _client.createAnimal(tag: tag, breed: breed);
      await refreshHerd();
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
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

  /// Step 1 ('Calculating dimensions...'): detect yellow sticker & return approval preview.
  Future<StickerPreviewResult?> previewSticker({
    required Uint8List imageBytes,
    required String filename,
    double? stickerCmOverride,
  }) async {
    _setBusy(true, 'Calculating dimensions...');
    try {
      return await _client.stickerPreview(
        imageBytes: imageBytes,
        filename: filename,
        stickerDiameterCm: stickerCmOverride ?? _stickerDiameterCm,
      );
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _setBusy(false, null);
    }
  }

  /// Step 2 ('Estimating cattle weight...'): run weight prediction with approved sticker.
  Future<PredictionResult?> predictApproved({
    required Uint8List imageBytes,
    required String filename,
    required StickerPreviewInfo approvedSticker,
    double? stickerCmOverride,
    int? animalId,
  }) async {
    _setBusy(true, 'Estimating cattle weight...');
    try {
      final result = await _client.predict(
        imageBytes: imageBytes,
        filename: filename,
        stickerDiameterCm: stickerCmOverride ?? _stickerDiameterCm,
        animalId: animalId,
        verifiedCenterX: approvedSticker.centerX,
        verifiedCenterY: approvedSticker.centerY,
        verifiedRadiusPx: approvedSticker.radiusPx,
      );
      _lastResult = result;
      _lastOriginalBytes = imageBytes;
      await refreshHerd();
      return result;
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
    _setBusy(true, 'Saving actual weight...');
    try {
      final updated = await _client.updateMeasurementActualWeight(
        measurementId: measurementId,
        actualKg: actualKg,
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

  void _setBusy(bool busy, String? label) {
    _isLoading = busy;
    _loadingLabel = label;
    if (busy) _errorMessage = null;
    notifyListeners();
  }
}
