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

class MeasurementRecord {
  const MeasurementRecord({
    required this.id,
    this.animalId,
    required this.imagePath,
    required this.predictedKg,
    this.actualKg,
    required this.stickerCm,
    required this.modelVersion,
    required this.createdAt,
  });

  final int id;
  final int? animalId;
  final String imagePath;
  final double predictedKg;
  final double? actualKg;
  final double stickerCm;
  final String modelVersion;
  final DateTime createdAt;

  factory MeasurementRecord.fromJson(Map<String, dynamic> json) {
    return MeasurementRecord(
      id: json['id'] as int,
      animalId: json['animal_id'] as int?,
      imagePath: json['image_path'] as String,
      predictedKg: (json['predicted_kg'] as num).toDouble(),
      actualKg: (json['actual_kg'] as num?)?.toDouble(),
      stickerCm: (json['sticker_cm'] as num).toDouble(),
      modelVersion: json['model_version'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class Animal {
  const Animal({
    required this.id,
    required this.tag,
    this.breed,
    required this.createdAt,
    this.measurements = const [],
  });

  final int id;
  final String tag;
  final String? breed;
  final DateTime createdAt;
  final List<MeasurementRecord> measurements;

  factory Animal.fromJson(Map<String, dynamic> json) {
    final rawMeasurements = json['measurements'] as List<dynamic>? ?? [];
    return Animal(
      id: json['id'] as int,
      tag: json['tag'] as String,
      breed: json['breed'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      measurements: rawMeasurements
          .map((e) => MeasurementRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
