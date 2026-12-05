/// Typed results for the on-device cephalometry pipeline.
///
/// Coordinates are normalised 0..1 against the original image, while
/// `pixelX`/`pixelY` keep the exact model output in original-image pixels.
library;

class LandmarkPoint {
  const LandmarkPoint({
    required this.index,
    required this.name,
    required this.x,
    required this.y,
    required this.pixelX,
    required this.pixelY,
  });

  final int index;
  final String name;

  /// Normalised 0..1 on the original image.
  final double x;
  final double y;

  /// Original-image pixel coordinates.
  final double pixelX;
  final double pixelY;
}

class AngleMeasurement {
  const AngleMeasurement({
    required this.code,
    required this.value,
    required this.rawValue,
    this.unit = 'deg',
    this.normalRange,
    this.formula,
    this.landmarks = const <String>[],
    this.status = 'available',
  });

  final String code;

  /// Value rounded exactly like Python `round(value, 1)`.
  final double value;

  /// Unrounded value for internal use.
  final double rawValue;

  final String unit;
  final List<double>? normalRange;
  final String? formula;
  final List<String> landmarks;
  final String status;

  String get displayValue => '${value.toStringAsFixed(1)} $unit';
}

class AnalysisWarning {
  const AnalysisWarning({
    required this.angle,
    required this.reason,
    this.missingLandmarks = const <String>[],
  });

  final String angle;
  final String reason;
  final List<String> missingLandmarks;

  Map<String, Object?> toJson() => <String, Object?>{
    'angle': angle,
    'reason': reason,
    'missing_landmarks': missingLandmarks,
  };

  @override
  String toString() => '$angle: $reason';
}

class IncisorGeometry {
  const IncisorGeometry({
    required this.facingSign,
    this.upperValid,
    this.lowerValid,
    this.warnings = const <String>[],
  });

  final double facingSign;
  final bool? upperValid;
  final bool? lowerValid;
  final List<String> warnings;

  Map<String, Object?> toJson() => <String, Object?>{
    'facing_sign': facingSign,
    'upper_valid': upperValid,
    'lower_valid': lowerValid,
    'warnings': warnings,
  };
}

class CalibrationInfo {
  const CalibrationInfo({
    required this.available,
    this.mmPerPixel,
    this.warning,
  });

  final bool available;
  final double? mmPerPixel;
  final String? warning;

  Map<String, Object?> toJson() => <String, Object?>{
    'available': available,
    'mm_per_pixel': mmPerPixel,
    'source': available ? 'provided' : 'missing',
    'warning': warning,
  };
}

class ModelInfo {
  const ModelInfo({
    required this.name,
    required this.revision,
    required this.repoId,
    required this.license,
    this.path,
  });

  final String name;
  final String revision;
  final String repoId;
  final String license;
  final String? path;
}

/// Complete typed analysis payload. `CephalometryResult` exposes the same
/// data plus the legacy UI fields (`List<Offset>`, `List<Measurement>`).
class CephalometryAnalysis {
  const CephalometryAnalysis({
    required this.landmarks,
    required this.angles,
    required this.warnings,
    required this.calibration,
    required this.model,
    required this.incisorGeometry,
    required this.imageWidth,
    required this.imageHeight,
    required this.mirroredForInference,
  });

  final List<LandmarkPoint> landmarks;
  final List<AngleMeasurement> angles;
  final List<AnalysisWarning> warnings;
  final CalibrationInfo calibration;
  final ModelInfo model;
  final IncisorGeometry incisorGeometry;
  final int imageWidth;
  final int imageHeight;
  final bool mirroredForInference;
}
