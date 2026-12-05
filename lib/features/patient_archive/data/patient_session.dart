import 'dart:convert';
import 'package:odf_ai/core/database/time_utils.dart';

enum SessionStatus {
  draft('draft', 'Draft'),
  finalized('final', 'Final');

  const SessionStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static SessionStatus fromDb(String? raw) =>
      raw == 'final' ? SessionStatus.finalized : SessionStatus.draft;
}

enum LandmarksSource {
  none('none'),
  ai('ai'),
  manual('manual'),
  aiCorrected('ai_corrected');

  const LandmarksSource(this.dbValue);
  final String dbValue;

  static LandmarksSource fromDb(String? raw) {
    for (final value in LandmarksSource.values) {
      if (value.dbValue == raw) return value;
    }
    return LandmarksSource.none;
  }
}

/// Normalized 0..1 landmark coordinate stored in session JSON.
class Offset01 {
  const Offset01({required this.x, required this.y});

  final double x;
  final double y;

  Map<String, double> toJson() => {'x': x, 'y': y};

  factory Offset01.fromJson(Map<String, dynamic> json) => Offset01(
        x: (json['x'] as num).toDouble().clamp(0.0, 1.0),
        y: (json['y'] as num).toDouble().clamp(0.0, 1.0),
      );

  @override
  bool operator ==(Object other) =>
      other is Offset01 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class MeasurementRecord {
  const MeasurementRecord({
    this.id,
    required this.sessionId,
    required this.code,
    required this.label,
    required this.value,
    required this.unit,
  });

  final int? id;
  final String sessionId;
  final String code;
  final String label;
  final double value;
  final String unit;

  factory MeasurementRecord.fromMap(Map<String, Object?> map) => MeasurementRecord(
        id: (map['id'] as num?)?.toInt(),
        sessionId: map['session_id'] as String,
        code: map['code'] as String,
        label: map['label'] as String,
        value: (map['value'] as num).toDouble(),
        unit: map['unit'] as String,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'session_id': sessionId,
        'code': code,
        'label': label,
        'value': value,
        'unit': unit,
      };
}

class PatientSession {
  const PatientSession({
    required this.id,
    required this.patientId,
    required this.sessionDate,
    this.status = SessionStatus.draft,
    this.summary,
    required this.originalImagePath,
    this.croppedImagePath,
    this.annotatedImagePath,
    required this.widthPx,
    required this.heightPx,
    this.mmPerPixel,
    this.aiModelVersion,
    this.landmarksSource = LandmarksSource.none,
    this.landmarks = const {},
    required this.createdAt,
    required this.updatedAt,
    this.finalizedAt,
    this.measurements = const [],
    this.findings = const [],
  });

  final String id;
  final String patientId;
  final String sessionDate;
  final SessionStatus status;
  final String? summary;
  final String originalImagePath;
  final String? croppedImagePath;
  final String? annotatedImagePath;
  final int widthPx;
  final int heightPx;
  final double? mmPerPixel;
  final String? aiModelVersion;
  final LandmarksSource landmarksSource;
  final Map<String, Offset01> landmarks;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? finalizedAt;
  final List<MeasurementRecord> measurements;
  final List<String> findings;

  String get displayImageName =>
      originalImagePath.split(RegExp(r'[/\\]')).last;

  static Map<String, Offset01> decodeLandmarks(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return const {};
      final result = <String, Offset01>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          result[entry.key] = Offset01.fromJson(value);
        } else if (value is Map) {
          result[entry.key] = Offset01.fromJson(Map<String, dynamic>.from(value));
        }
      }
      return Map.unmodifiable(result);
    } catch (_) {
      return const {};
    }
  }

  static String encodeLandmarks(Map<String, Offset01> landmarks) =>
      jsonEncode({for (final e in landmarks.entries) e.key: e.value.toJson()});

  factory PatientSession.fromMap(
    Map<String, Object?> map, {
    List<MeasurementRecord> measurements = const [],
    List<String> findings = const [],
  }) {
    return PatientSession(
      id: map['id'] as String,
      patientId: map['patient_id'] as String,
      sessionDate: map['session_date'] as String,
      status: SessionStatus.fromDb(map['status'] as String?),
      summary: map['summary'] as String?,
      originalImagePath: map['original_image_path'] as String,
      croppedImagePath: map['cropped_image_path'] as String?,
      annotatedImagePath: map['annotated_image_path'] as String?,
      widthPx: (map['width_px'] as num).toInt(),
      heightPx: (map['height_px'] as num).toInt(),
      mmPerPixel: (map['mm_per_pixel'] as num?)?.toDouble(),
      aiModelVersion: map['ai_model_version'] as String?,
      landmarksSource: LandmarksSource.fromDb(map['landmarks_source'] as String?),
      landmarks: decodeLandmarks(map['landmarks'] as String?),
      createdAt: TimeUtils.parseIsoUtc(map['created_at'] as String?) ??
          DateTime.now().toUtc(),
      updatedAt: TimeUtils.parseIsoUtc(map['updated_at'] as String?) ??
          DateTime.now().toUtc(),
      finalizedAt: TimeUtils.parseIsoUtc(map['finalized_at'] as String?),
      measurements: List.unmodifiable(measurements),
      findings: List.unmodifiable(findings),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'patient_id': patientId,
        'session_date': sessionDate,
        'status': status.dbValue,
        'summary': summary,
        'original_image_path': originalImagePath,
        'cropped_image_path': croppedImagePath,
        'annotated_image_path': annotatedImagePath,
        'width_px': widthPx,
        'height_px': heightPx,
        'mm_per_pixel': mmPerPixel,
        'ai_model_version': aiModelVersion,
        'landmarks_source': landmarksSource.dbValue,
        'landmarks': encodeLandmarks(landmarks),
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'finalized_at': finalizedAt?.toUtc().toIso8601String(),
      };
}
