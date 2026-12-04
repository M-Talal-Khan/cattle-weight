import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/prediction.dart';

class ApiException implements Exception {
  ApiException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}

class ApiClient {
  ApiClient(String baseUrl) : _dio = _buildDio(baseUrl);

  final Dio _dio;

  static Dio _buildDio(String baseUrl) {
    final normalized = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Dio(
      BaseOptions(
        baseUrl: normalized,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 90),
        sendTimeout: const Duration(seconds: 60),
      ),
    );
  }

  Future<Map<String, dynamic>> health() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/api/v1/health');
      return resp.data ?? {};
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<PredictionResult> predict({
    required Uint8List imageBytes,
    required String filename,
    required double stickerDiameterCm,
    int? animalId,
  }) async {
    try {
      final form = FormData.fromMap({
        'image': MultipartFile.fromBytes(imageBytes, filename: filename),
        'sticker_diameter_cm': stickerDiameterCm.toString(),
        if (animalId != null) 'animal_id': animalId.toString(),
      });
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/predict',
        data: form,
      );
      return PredictionResult.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<List<Animal>> listAnimals() async {
    try {
      final resp = await _dio.get<List<dynamic>>('/api/v1/animals');
      final items = resp.data ?? [];
      return items
          .map((e) => Animal.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Animal> createAnimal({required String tag, String? breed}) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/animals',
        data: {
          'tag': tag,
          if (breed != null && breed.isNotEmpty) 'breed': breed,
        },
      );
      return Animal.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Animal> getAnimal(int animalId) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '/api/v1/animals/$animalId',
      );
      return Animal.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ApiException _mapError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is Map<String, dynamic>) {
        return ApiException(
          detail['code'] as String? ?? 'API_ERROR',
          detail['message'] as String? ?? 'Request failed.',
        );
      }
      if (detail is String) {
        return ApiException('API_ERROR', detail);
      }
    }
    return ApiException(
      'NETWORK_ERROR',
      e.message ?? 'Could not reach server. Check server URL in Settings.',
    );
  }
}
