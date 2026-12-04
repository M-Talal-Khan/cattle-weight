import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prediction.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  static const _keyServerUrl = 'server_url';
  static const _keyStickerCm = 'sticker_diameter_cm';

  String _serverUrl = defaultServerUrl();
  double _stickerDiameterCm = 4.4;
  bool _isLoading = false;
  String? _errorMessage;
  String? _healthSummary;
  PredictionResult? _lastResult;
  List<Animal> _animals = [];

  static String defaultServerUrl() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  String get serverUrl => _serverUrl;
  double get stickerDiameterCm => _stickerDiameterCm;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get healthSummary => _healthSummary;
  PredictionResult? get lastResult => _lastResult;
  List<Animal> get animals => _animals;

  ApiClient get _client => ApiClient(_serverUrl);

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString(_keyServerUrl) ?? defaultServerUrl();
    _stickerDiameterCm = prefs.getDouble(_keyStickerCm) ?? 4.4;
    notifyListeners();
    await refreshAnimals();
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

  Future<bool> testConnection() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final data = await _client.health();
      _healthSummary =
          'Status: ${data['status']} | DB: ${data['database']} | v${data['version']}';
      return true;
    } catch (e) {
      _healthSummary = null;
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAnimals() async {
    try {
      _animals = await _client.listAnimals();
      _errorMessage = null;
    } catch (_) {
      // Keep UI usable offline or before backend URL is configured.
    }
    notifyListeners();
  }

  Future<Animal?> createAnimal({required String tag, String? breed}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await _client.createAnimal(tag: tag, breed: breed);
      await refreshAnimals();
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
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

  Future<PredictionResult?> predict({
    required Uint8List imageBytes,
    required String filename,
    int? animalId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _client.predict(
        imageBytes: imageBytes,
        filename: filename,
        stickerDiameterCm: _stickerDiameterCm,
        animalId: animalId,
      );
      _lastResult = result;
      await refreshAnimals();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
