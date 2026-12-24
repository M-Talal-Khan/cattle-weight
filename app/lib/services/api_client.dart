import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/prediction.dart';

class ApiException implements Exception {
  ApiException(this.code, this.message, {this.statusCode});

  final String code;
  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(String baseUrl, {String? bearerToken})
      : _dio = _buildDio(baseUrl, bearerToken);

  final Dio _dio;

  static Dio _buildDio(String baseUrl, String? bearerToken) {
    final normalized = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Dio(
      BaseOptions(
        baseUrl: normalized,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 300),
        sendTimeout: const Duration(seconds: 60),
        headers: {
          if (bearerToken != null && bearerToken.isNotEmpty)
            'Authorization': 'Bearer $bearerToken',
        },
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

  Future<ModelMemoryStatus> getMemoryStatus() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '/api/v1/system/memory',
      );
      return ModelMemoryStatus.fromJson(resp.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<ModelMemoryStatus> setMemoryMode(
    ModelMemoryMode mode, {
    bool preload = false,
  }) async {
    try {
      final resp = await _dio.put<Map<String, dynamic>>(
        '/api/v1/system/memory',
        data: {'memory_mode': mode.apiKey, 'preload': preload},
      );
      return ModelMemoryStatus.fromJson(resp.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<ModelMemoryStatus> offloadModels() async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/system/memory/offload',
      );
      return ModelMemoryStatus.fromJson(resp.data ?? const {});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AuthSession> register({
    required String email,
    required String fullName,
    required String password,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/register',
        data: {
          'email': email.trim(),
          'full_name': fullName.trim(),
          'password': password,
        },
      );
      return AuthSession.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      return AuthSession.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<UserProfile> getMe() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/api/v1/auth/me');
      return UserProfile.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<StickerPreviewResult> stickerPreview({
    required Uint8List imageBytes,
    required String filename,
    required double stickerDiameterCm,
    String? requestId,
    bool holdModels = false,
    CancelToken? cancelToken,
  }) async {
    try {
      final form = FormData.fromMap({
        'image': MultipartFile.fromBytes(imageBytes, filename: filename),
        'sticker_diameter_cm': stickerDiameterCm.toString(),
        if (holdModels) 'hold_models': 'true',
        'request_id': ?requestId,
      });
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/predict/sticker-preview',
        data: form,
        cancelToken: cancelToken,
      );
      return StickerPreviewResult.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<PredictionResult> predict({
    required Uint8List imageBytes,
    required String filename,
    required double stickerDiameterCm,
    int? animalId,
    double? actualKg,
    double? verifiedCenterX,
    double? verifiedCenterY,
    double? verifiedRadiusPx,
    String? requestId,
    bool holdModels = false,
    CancelToken? cancelToken,
  }) async {
    try {
      final form = FormData.fromMap({
        'image': MultipartFile.fromBytes(imageBytes, filename: filename),
        'sticker_diameter_cm': stickerDiameterCm.toString(),
        if (animalId != null) 'animal_id': animalId.toString(),
        if (actualKg != null && actualKg > 0) 'actual_kg': actualKg.toString(),
        if (verifiedCenterX != null)
          'verified_center_x': verifiedCenterX.toString(),
        if (verifiedCenterY != null)
          'verified_center_y': verifiedCenterY.toString(),
        if (verifiedRadiusPx != null)
          'verified_radius_px': verifiedRadiusPx.toString(),
        if (holdModels) 'hold_models': 'true',
        'request_id': ?requestId,
      });
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/predict',
        data: form,
        cancelToken: cancelToken,
      );
      return PredictionResult.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AsyncPredictStart> startAsyncPrediction({
    required Uint8List imageBytes,
    required String filename,
    required double stickerDiameterCm,
    int? animalId,
    double? actualKg,
    double? verifiedCenterX,
    double? verifiedCenterY,
    double? verifiedRadiusPx,
    String? requestId,
    bool holdModels = false,
    CancelToken? cancelToken,
  }) async {
    try {
      final form = FormData.fromMap({
        'image': MultipartFile.fromBytes(imageBytes, filename: filename),
        'sticker_diameter_cm': stickerDiameterCm.toString(),
        if (animalId != null) 'animal_id': animalId.toString(),
        if (actualKg != null && actualKg > 0) 'actual_kg': actualKg.toString(),
        if (verifiedCenterX != null)
          'verified_center_x': verifiedCenterX.toString(),
        if (verifiedCenterY != null)
          'verified_center_y': verifiedCenterY.toString(),
        if (verifiedRadiusPx != null)
          'verified_radius_px': verifiedRadiusPx.toString(),
        if (holdModels) 'hold_models': 'true',
        'request_id': ?requestId,
      });
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/predict/async',
        data: form,
        cancelToken: cancelToken,
      );
      return AsyncPredictStart.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AsyncPredictJobStatus> getPredictionJobStatus(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '/api/v1/predict/jobs/$jobId',
        cancelToken: cancelToken,
      );
      return AsyncPredictJobStatus.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> cancelPrediction(String requestId) async {
    try {
      await _dio.post<void>('/api/v1/predict/cancel/$requestId');
    } catch (_) {
      // Best-effort abort alongside socket CancelToken cancellation.
    }
  }

  Future<MeasurementRecord> updateMeasurementActualWeight({
    required int measurementId,
    required double actualKg,
  }) {
    return updateMeasurement(
      measurementId: measurementId,
      payload: {'actual_kg': actualKg},
    );
  }

  Future<MeasurementRecord> updateMeasurement({
    required int measurementId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final resp = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/measurements/$measurementId',
        data: payload,
      );
      return MeasurementRecord.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> deleteMeasurement(int measurementId) async {
    try {
      await _dio.delete<void>('/api/v1/measurements/$measurementId');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Uint8List> fetchMeasurementImageBytes(int measurementId) async {
    try {
      final resp = await _dio.get<List<int>>(
        '/api/v1/measurements/$measurementId/image',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(resp.data ?? const []);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<List<MeasurementRecord>> listMeasurements({int limit = 50}) async {
    try {
      final resp = await _dio.get<List<dynamic>>(
        '/api/v1/measurements',
        queryParameters: {'limit': limit},
      );
      final items = resp.data ?? [];
      return items
          .map((e) => MeasurementRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<List<SampleImageItem>> listSamples() async {
    try {
      final resp = await _dio.get<List<dynamic>>('/api/v1/samples');
      final items = resp.data ?? [];
      return items
          .map((e) => SampleImageItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Uint8List> fetchSampleBytes(String filename) async {
    try {
      final resp = await _dio.get<List<int>>(
        '/api/v1/samples/$filename',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(resp.data ?? const []);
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

  Future<Animal> createAnimal({
    required String tag,
    String? breed,
    String? category,
    AnimalStatus status = AnimalStatus.active,
    double? targetWeightKg,
    String? notes,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/animals',
        data: {
          'tag': tag,
          if (breed != null && breed.trim().isNotEmpty) 'breed': breed.trim(),
          if (category != null && category.trim().isNotEmpty)
            'category': category.trim(),
          'status': status.apiKey,
          if (targetWeightKg != null && targetWeightKg > 0)
            'target_weight_kg': targetWeightKg,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return Animal.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Animal> updateAnimal({
    required int animalId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final resp = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/animals/$animalId',
        data: payload,
      );
      return Animal.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> deleteAnimal(
    int animalId, {
    bool deleteMeasurements = false,
  }) async {
    try {
      await _dio.delete<void>(
        '/api/v1/animals/$animalId',
        queryParameters: {'delete_measurements': deleteMeasurements},
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<MeasurementRecord> createManualMeasurement({
    required int animalId,
    required double weightKg,
    String? notes,
    DateTime? recordedAt,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/animals/$animalId/measurements',
        data: {
          'weight_kg': weightKg,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          if (recordedAt != null)
            'recorded_at': recordedAt.toUtc().toIso8601String(),
        },
      );
      return MeasurementRecord.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<MeasurementRecord> createStandaloneManualMeasurement({
    int? animalId,
    required double weightKg,
    String? notes,
    DateTime? recordedAt,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/measurements/manual',
        data: {
          'weight_kg': weightKg,
          'animal_id': animalId,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          if (recordedAt != null)
            'recorded_at': recordedAt.toUtc().toIso8601String(),
        },
      );
      return MeasurementRecord.fromJson(resp.data!);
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
    if (CancelToken.isCancel(e)) {
      return ApiException('CANCELLED', 'Cancelled by user.');
    }
    final code = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is Map<String, dynamic>) {
        return ApiException(
          detail['code'] as String? ?? 'API_ERROR',
          detail['message'] as String? ?? 'Request failed.',
          statusCode: code,
        );
      }
      if (detail is String) {
        return ApiException('API_ERROR', detail, statusCode: code);
      }
    }
    return ApiException(
      'NETWORK_ERROR',
      'Could not reach server. Verify the backend is running and check Settings.',
      statusCode: code,
    );
  }
}
