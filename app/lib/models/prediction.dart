import 'dart:typed_data';

enum PublicRoute { landing, about, research, auth }

enum QueueFilter { all, needsCheck, inProgress, done }

enum ModelMemoryMode {
  onDemand('on_demand', 'On-Demand Load & Auto-Offload'),
  keepLoaded('keep_loaded', 'Keep All Models Loaded');

  const ModelMemoryMode(this.apiKey, this.label);

  final String apiKey;
  final String label;

  static ModelMemoryMode fromApi(String? raw) {
    return raw == 'keep_loaded'
        ? ModelMemoryMode.keepLoaded
        : ModelMemoryMode.onDemand;
  }
}

class ModelMemoryStatus {
  const ModelMemoryStatus({
    required this.mode,
    required this.memoryMode,
    required this.loadedModels,
    required this.processRamMb,
  });

  final String mode;
  final ModelMemoryMode memoryMode;
  final List<String> loadedModels;
  final double processRamMb;

  factory ModelMemoryStatus.fromJson(Map<String, dynamic> json) {
    final rawLoaded = json['loaded_models'] as List<dynamic>? ?? const [];
    return ModelMemoryStatus(
      mode: json['mode'] as String? ?? 'stub',
      memoryMode: ModelMemoryMode.fromApi(json['memory_mode'] as String?),
      loadedModels: rawLoaded.map((e) => e.toString()).toList(),
      processRamMb: (json['process_ram_mb'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Famous livestock weight units — dataset & backend stay in kg,
/// while the UI converts and displays every weight in the user's preferred unit.
enum WeightUnit {
  kg,
  lb,
  maund,
  stone,
  quintal;

  String get key => name;

  static WeightUnit fromKey(String? raw) {
    for (final u in WeightUnit.values) {
      if (u.name == raw) return u;
    }
    return WeightUnit.kg;
  }

  String get symbol => switch (this) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb => 'lb',
    WeightUnit.maund => 'Maund',
    WeightUnit.stone => 'st',
    WeightUnit.quintal => 'q',
  };

  String get fullName => switch (this) {
    WeightUnit.kg => 'Kilograms (kg)',
    WeightUnit.lb => 'Pounds (lb)',
    WeightUnit.maund => 'Maunds / Mann (40 kg)',
    WeightUnit.stone => 'Stones (14 lb)',
    WeightUnit.quintal => 'Quintals (100 kg)',
  };

  String get conversionHint => switch (this) {
    WeightUnit.kg => 'Metric standard (1.0 × kg)',
    WeightUnit.lb => '1 kg = 2.205 lb (International livestock)',
    WeightUnit.maund => '1 Maund = 40 kg (South Asian Mandi standard)',
    WeightUnit.stone => '1 Stone = 14 lb (6.35 kg)',
    WeightUnit.quintal => '1 Quintal = 100 kg',
  };

  int get decimals => switch (this) {
    WeightUnit.kg => 1,
    WeightUnit.lb => 1,
    WeightUnit.maund => 2,
    WeightUnit.stone => 1,
    WeightUnit.quintal => 2,
  };

  double fromKg(double kg) => switch (this) {
    WeightUnit.kg => kg,
    WeightUnit.lb => kg * 2.20462262,
    WeightUnit.maund => kg / 40.0,
    WeightUnit.stone => kg / 6.35029318,
    WeightUnit.quintal => kg / 100.0,
  };

  double toKg(double valueInUnit) => switch (this) {
    WeightUnit.kg => valueInUnit,
    WeightUnit.lb => valueInUnit / 2.20462262,
    WeightUnit.maund => valueInUnit * 40.0,
    WeightUnit.stone => valueInUnit * 6.35029318,
    WeightUnit.quintal => valueInUnit * 100.0,
  };

  String formatKg(double kg) => '${fromKg(kg).toStringAsFixed(decimals)} $symbol';
}

enum QueueStage {
  detectingSticker,
  awaitingApproval,
  queuedForEstimation,
  estimatingWeight,
  completed,
  failed,
}

class WeighQueueItem {
  WeighQueueItem({
    required this.id,
    required this.filename,
    required this.imageBytes,
    required this.stickerCm,
    this.animalId,
    this.knownActualKg,
    this.stage = QueueStage.detectingSticker,
    this.stickerPreview,
    this.manualCenterX,
    this.manualCenterY,
    this.manualRadiusPx,
    this.result,
    this.errorMessage,
    this.activeRequestId,
    this.cancelled = false,
    required this.addedAt,
  });

  final String id;
  final String filename;
  final Uint8List imageBytes;
  double stickerCm;
  int? animalId;
  double? knownActualKg;
  QueueStage stage;
  StickerPreviewResult? stickerPreview;
  double? manualCenterX;
  double? manualCenterY;
  double? manualRadiusPx;
  PredictionResult? result;
  String? errorMessage;
  String? activeRequestId;
  bool cancelled;
  final DateTime addedAt;

  bool get hasManualSticker =>
      manualCenterX != null &&
      manualCenterY != null &&
      manualRadiusPx != null &&
      manualRadiusPx! > 0;

  bool get hasUsableSticker =>
      hasManualSticker || stickerPreview != null;

  double? get effectiveCenterX =>
      manualCenterX ?? stickerPreview?.sticker.centerX;
  double? get effectiveCenterY =>
      manualCenterY ?? stickerPreview?.sticker.centerY;
  double? get effectiveRadiusPx =>
      manualRadiusPx ?? stickerPreview?.sticker.radiusPx;
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.createdAt,
  });

  final int id;
  final String email;
  final String fullName;
  final DateTime createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as int,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'full_name': fullName,
    'created_at': createdAt.toIso8601String(),
  };
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.user,
  });

  final String accessToken;
  final UserProfile user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['access_token'] as String,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class StickerInfo {
  const StickerInfo({
    required this.found,
    required this.radiusPx,
    required this.scaleFactor,
  });

  final bool found;
  final double radiusPx;
  final double scaleFactor;

  factory StickerInfo.fromJson(Map<String, dynamic> json) {
    return StickerInfo(
      found: json['found'] as bool? ?? false,
      radiusPx: (json['radius_px'] as num?)?.toDouble() ?? 0.0,
      scaleFactor: (json['scale_factor'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class StickerPreviewInfo {
  const StickerPreviewInfo({
    required this.found,
    required this.centerX,
    required this.centerY,
    required this.radiusPx,
    required this.diameterPx,
    required this.scaleFactor,
  });

  final bool found;
  final double centerX;
  final double centerY;
  final double radiusPx;
  final double diameterPx;
  final double scaleFactor;

  factory StickerPreviewInfo.fromJson(Map<String, dynamic> json) {
    return StickerPreviewInfo(
      found: json['found'] as bool? ?? false,
      centerX: (json['center_x'] as num?)?.toDouble() ?? 0.0,
      centerY: (json['center_y'] as num?)?.toDouble() ?? 0.0,
      radiusPx: (json['radius_px'] as num?)?.toDouble() ?? 0.0,
      diameterPx: (json['diameter_px'] as num?)?.toDouble() ?? 0.0,
      scaleFactor: (json['scale_factor'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class StickerPreviewResult {
  const StickerPreviewResult({
    required this.sticker,
    required this.previewPngBase64,
    required this.zoomPngBase64,
    required this.timingMs,
    required this.mode,
  });

  final StickerPreviewInfo sticker;
  final String previewPngBase64;
  final String zoomPngBase64;
  final Map<String, int> timingMs;
  final String mode;

  factory StickerPreviewResult.fromJson(Map<String, dynamic> json) {
    final rawTiming = json['timing_ms'] as Map<String, dynamic>? ?? {};
    return StickerPreviewResult(
      sticker: StickerPreviewInfo.fromJson(
        json['sticker'] as Map<String, dynamic>? ?? {},
      ),
      previewPngBase64: json['preview_png_base64'] as String? ?? '',
      zoomPngBase64: json['zoom_png_base64'] as String? ?? '',
      timingMs: rawTiming.map((k, v) => MapEntry(k, (v as num).toInt())),
      mode: json['mode'] as String? ?? 'stub',
    );
  }
}

class MeasurementsCm {
  const MeasurementsCm({
    required this.heartGirth,
    required this.bodyLength,
    required this.withersHeight,
    required this.hipHeight,
  });

  final double heartGirth;
  final double bodyLength;
  final double withersHeight;
  final double hipHeight;

  factory MeasurementsCm.fromJson(Map<String, dynamic> json) {
    return MeasurementsCm(
      heartGirth: (json['heart_girth'] as num?)?.toDouble() ?? 0.0,
      bodyLength: (json['body_length'] as num?)?.toDouble() ?? 0.0,
      withersHeight: (json['withers_height'] as num?)?.toDouble() ?? 0.0,
      hipHeight: (json['hip_height'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PredictionResult {
  const PredictionResult({
    this.measurementId,
    this.animalId,
    required this.weightKg,
    required this.sticker,
    required this.measurementsCm,
    required this.overlayPngBase64,
    required this.timingMs,
    required this.modelVersion,
  });

  final int? measurementId;
  final int? animalId;
  final double weightKg;
  final StickerInfo sticker;
  final MeasurementsCm measurementsCm;
  final String overlayPngBase64;
  final Map<String, int> timingMs;
  final String modelVersion;

  int get totalLatencyMs => timingMs.values.fold(0, (a, b) => a + b);

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    final rawTiming = json['timing_ms'] as Map<String, dynamic>? ?? {};
    return PredictionResult(
      measurementId: json['measurement_id'] as int?,
      animalId: json['animal_id'] as int?,
      weightKg: (json['weight_kg'] as num).toDouble(),
      sticker: StickerInfo.fromJson(
        json['sticker'] as Map<String, dynamic>? ?? {},
      ),
      measurementsCm: MeasurementsCm.fromJson(
        json['measurements_cm'] as Map<String, dynamic>? ?? {},
      ),
      overlayPngBase64: json['overlay_png_base64'] as String? ?? '',
      timingMs: rawTiming.map((k, v) => MapEntry(k, (v as num).toInt())),
      modelVersion: json['model_version'] as String? ?? 'unknown',
    );
  }
}

class AsyncPredictStart {
  const AsyncPredictStart({
    required this.jobId,
    required this.requestId,
    required this.status,
  });

  final String jobId;
  final String requestId;
  final String status;

  factory AsyncPredictStart.fromJson(Map<String, dynamic> json) {
    return AsyncPredictStart(
      jobId: json['job_id'] as String,
      requestId: json['request_id'] as String? ?? '',
      status: json['status'] as String? ?? 'running',
    );
  }
}

class AsyncPredictJobStatus {
  const AsyncPredictJobStatus({
    required this.jobId,
    required this.status,
    this.result,
    this.errorCode,
    this.errorMessage,
  });

  final String jobId;
  final String status;
  final PredictionResult? result;
  final String? errorCode;
  final String? errorMessage;

  factory AsyncPredictJobStatus.fromJson(Map<String, dynamic> json) {
    final rawResult = json['result'] as Map<String, dynamic>?;
    return AsyncPredictJobStatus(
      jobId: json['job_id'] as String,
      status: json['status'] as String? ?? 'failed',
      result: rawResult != null ? PredictionResult.fromJson(rawResult) : null,
      errorCode: json['error_code'] as String?,
      errorMessage: json['error_message'] as String?,
    );
  }
}

const List<String> kCattleCategories = [
  'Bull / Steer',
  'Cow',
  'Heifer',
  'Calf',
];

enum AnimalStatus {
  active('active', 'Active'),
  readyForSale('ready_for_sale', 'Ready for Sale'),
  sold('sold', 'Sold'),
  archived('archived', 'Archived');

  const AnimalStatus(this.apiKey, this.label);

  final String apiKey;
  final String label;

  bool get isActiveInHerd =>
      this == AnimalStatus.active || this == AnimalStatus.readyForSale;

  static AnimalStatus fromApi(String? raw) {
    for (final s in AnimalStatus.values) {
      if (s.apiKey == raw) return s;
    }
    return AnimalStatus.active;
  }
}

class MeasurementRecord {
  const MeasurementRecord({
    required this.id,
    this.animalId,
    required this.imagePath,
    required this.predictedKg,
    this.actualKg,
    required this.stickerCm,
    required this.modelVersion,
    this.notes,
    this.isManual = false,
    required this.createdAt,
  });

  final int id;
  final int? animalId;
  final String imagePath;
  final double predictedKg;
  final double? actualKg;
  final double stickerCm;
  final String modelVersion;
  final String? notes;
  final bool isManual;
  final DateTime createdAt;

  /// Authoritative weight: physical/real weight when logged, else AI estimate.
  double get effectiveKg => actualKg ?? predictedKg;

  factory MeasurementRecord.fromJson(Map<String, dynamic> json) {
    return MeasurementRecord(
      id: json['id'] as int,
      animalId: json['animal_id'] as int?,
      imagePath: json['image_path'] as String,
      predictedKg: (json['predicted_kg'] as num).toDouble(),
      actualKg: (json['actual_kg'] as num?)?.toDouble(),
      stickerCm: (json['sticker_cm'] as num).toDouble(),
      modelVersion: json['model_version'] as String,
      notes: json['notes'] as String?,
      isManual: json['is_manual'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class SampleImageItem {
  const SampleImageItem({
    required this.filename,
    required this.label,
    required this.suggestedStickerCm,
    this.actualKg,
  });

  final String filename;
  final String label;
  final double suggestedStickerCm;
  final double? actualKg;

  factory SampleImageItem.fromJson(Map<String, dynamic> json) {
    return SampleImageItem(
      filename: json['filename'] as String,
      label: json['label'] as String,
      suggestedStickerCm:
          (json['suggested_sticker_cm'] as num?)?.toDouble() ?? 4.4,
      actualKg: (json['actual_kg'] as num?)?.toDouble(),
    );
  }
}

class Animal {
  const Animal({
    required this.id,
    required this.tag,
    this.breed,
    this.category,
    this.status = AnimalStatus.active,
    this.targetWeightKg,
    this.notes,
    required this.createdAt,
    this.latestWeightKg,
    this.startingWeightKg,
    this.previousWeightKg,
    this.totalGainKg,
    this.recentChangeKg,
    this.avgDailyGainKg,
    this.avgGainPerCheckupKg,
    this.daysSinceWeighed,
    this.estimatedDaysToTarget,
    this.measurementCount = 0,
    this.latestMeasuredAt,
    this.measurements = const [],
  });

  final int id;
  final String tag;
  final String? breed;
  final String? category;
  final AnimalStatus status;
  final double? targetWeightKg;
  final String? notes;
  final DateTime createdAt;
  final double? latestWeightKg;
  final double? startingWeightKg;
  final double? previousWeightKg;
  final double? totalGainKg;
  final double? recentChangeKg;
  final double? avgDailyGainKg;
  final double? avgGainPerCheckupKg;
  final int? daysSinceWeighed;
  final int? estimatedDaysToTarget;
  final int measurementCount;
  final DateTime? latestMeasuredAt;
  final List<MeasurementRecord> measurements;

  bool get needsWeighIn =>
      status.isActiveInHerd &&
      (latestWeightKg == null ||
          (daysSinceWeighed != null && daysSinceWeighed! >= 14));

  bool get targetReached =>
      targetWeightKg != null &&
      latestWeightKg != null &&
      latestWeightKg! >= targetWeightKg!;

  double? get targetProgress {
    if (targetWeightKg == null ||
        targetWeightKg! <= 0 ||
        latestWeightKg == null) {
      return null;
    }
    return (latestWeightKg! / targetWeightKg!).clamp(0.0, 1.0);
  }

  factory Animal.fromJson(Map<String, dynamic> json) {
    final rawMeasurements = json['measurements'] as List<dynamic>? ?? [];
    final rawLatestAt = json['latest_measured_at'] as String?;
    return Animal(
      id: json['id'] as int,
      tag: json['tag'] as String,
      breed: json['breed'] as String?,
      category: json['category'] as String?,
      status: AnimalStatus.fromApi(json['status'] as String?),
      targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      latestWeightKg: (json['latest_weight_kg'] as num?)?.toDouble(),
      startingWeightKg: (json['starting_weight_kg'] as num?)?.toDouble(),
      previousWeightKg: (json['previous_weight_kg'] as num?)?.toDouble(),
      totalGainKg: (json['total_gain_kg'] as num?)?.toDouble(),
      recentChangeKg: (json['recent_change_kg'] as num?)?.toDouble(),
      avgDailyGainKg: (json['avg_daily_gain_kg'] as num?)?.toDouble(),
      avgGainPerCheckupKg:
          (json['avg_gain_per_checkup_kg'] as num?)?.toDouble(),
      daysSinceWeighed: (json['days_since_weighed'] as num?)?.toInt(),
      estimatedDaysToTarget:
          (json['estimated_days_to_target'] as num?)?.toInt(),
      measurementCount: (json['measurement_count'] as num?)?.toInt() ?? 0,
      latestMeasuredAt:
          rawLatestAt != null ? DateTime.parse(rawLatestAt) : null,
      measurements: rawMeasurements
          .map((e) => MeasurementRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
