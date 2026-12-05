import 'analysis_config.dart';
import 'analysis_result.dart';
import 'geometry.dart';
import 'quality_checks.dart';

class AngleComputation {
  const AngleComputation({
    required this.angles,
    required this.rawAngles,
    required this.warnings,
    required this.geometry,
    required this.usedIndex,
  });

  /// Rounded values, exactly like the Python `angles` mapping.
  final Map<String, double> angles;

  /// Unrounded values retained for internal use.
  final Map<String, double> rawAngles;

  final List<AnalysisWarning> warnings;
  final IncisorGeometry geometry;
  final Map<String, int> usedIndex;
}

/// Exact Dart port of `ceph_landmarks.angles.compute_cephalometric_angles`.
class AngleCalculator {
  AngleCalculator._();

  static AngleComputation compute(
    List<Point2> landmarks, {
    Map<String, int> index = kLandmarkIndex,
    Set<String> missingNotes = const <String>{},
    bool geometryValidation = true,
    Map<String, List<double>> validRanges = kValidRanges,
  }) {
    final geometry = geometryValidation
        ? QualityChecks.incisorOrientation(
            landmarks,
            index: index,
            missingNotes: missingNotes,
          )
        : const IncisorGeometry(facingSign: 1.0);

    final facing = geometry.facingSign;
    final angles = <String, double>{};
    final rawAngles = <String, double>{};
    final warnings = <AnalysisWarning>[];

    for (final angle in kAngleOrder) {
      final inputs = kAngleInputs[angle]!;
      final resolved = _resolvePoints(
        landmarks,
        index,
        missingNotes,
        inputs,
      );

      if (resolved.missing.isNotEmpty || resolved.invalid.isNotEmpty) {
        final details = <String>[];
        if (resolved.missing.isNotEmpty) {
          details.add(
            'missing landmark(s): '
            '${_missingDetail(resolved.missing, missingNotes)}',
          );
        }
        if (resolved.invalid.isNotEmpty) {
          details.add('invalid landmark(s): ${resolved.invalid.join(', ')}');
        }
        warnings.add(
          AnalysisWarning(angle: angle, reason: details.join('; ')),
        );
        continue;
      }

      final points = <String, Point2>{
        for (final entry in resolved.points.entries)
          entry.key: Geometry.canonicalize(entry.value, facing),
      };

      if ((angle == 'IMPA' || angle == 'FMIA') &&
          geometry.lowerValid == false) {
        warnings.add(
          AnalysisWarning(
            angle: angle,
            reason:
                'lower incisor geometry failed validation: '
                'tip is not anterior and superior to apex',
          ),
        );
        continue;
      }
      if (angle == 'U1-SN' && geometry.upperValid == false) {
        warnings.add(
          AnalysisWarning(
            angle: angle,
            reason:
                'upper incisor geometry failed validation: '
                'tip is not anterior and inferior to apex',
          ),
        );
        continue;
      }

      try {
        final value = _computeAngle(angle, points);
        rawAngles[angle] = value;
        angles[angle] = Geometry.roundOne(value);
      } on ArgumentError catch (error) {
        warnings.add(
          AnalysisWarning(
            angle: angle,
            reason: 'degenerate geometry: ${error.message}',
          ),
        );
      }
    }

    for (final warning in QualityChecks.angleRangeWarnings(
      angles,
      validRanges: validRanges,
    )) {
      warnings.add(warning);
      angles.remove(warning.angle);
    }

    final allInputs = <String>{
      for (final inputs in kAngleInputs.values) ...inputs,
    }.toList()
      ..sort();
    final usedIndex = <String, int>{
      for (final name in allInputs)
        if (index.containsKey(name) && !missingNotes.contains(name))
          name: index[name]!,
    };

    return AngleComputation(
      angles: angles,
      rawAngles: rawAngles,
      warnings: warnings,
      geometry: geometry,
      usedIndex: usedIndex,
    );
  }

  static double _computeAngle(String angle, Map<String, Point2> points) {
    switch (angle) {
      case 'SNA':
        return Geometry.angleThreePoints(points['S']!, points['N']!, points['A']!);
      case 'SNB':
        return Geometry.angleThreePoints(points['S']!, points['N']!, points['B']!);
      case 'ANB':
        final sna = Geometry.roundOne(
          Geometry.angleThreePoints(points['S']!, points['N']!, points['A']!),
        );
        final snb = Geometry.roundOne(
          Geometry.angleThreePoints(points['S']!, points['N']!, points['B']!),
        );
        return sna - snb;
      case 'FMA':
        return Geometry.angleTwoLines(
          points['Po']!,
          points['Or']!,
          points['Go']!,
          points['Me']!,
        );
      case 'IMPA':
        return Geometry.angleTwoLines(
          points['Me']!,
          points['Go']!,
          points['L1_root']!,
          points['L1']!,
        );
      case 'FMIA':
        return Geometry.angleTwoLines(
          points['Po']!,
          points['Or']!,
          points['L1_root']!,
          points['L1']!,
        );
      case 'U1-SN':
        return Geometry.angleTwoLines(
          points['S']!,
          points['N']!,
          points['U1']!,
          points['U1_root']!,
        );
      default:
        throw ArgumentError('Unknown angle $angle');
    }
  }

  static _ResolvedPoints _resolvePoints(
    List<Point2> landmarks,
    Map<String, int> index,
    Set<String> missingNotes,
    List<String> inputs,
  ) {
    final points = <String, Point2>{};
    final missing = <String>[];
    final invalid = <String>[];

    for (final name in inputs) {
      if (missingNotes.contains(name)) {
        missing.add(name);
        continue;
      }
      final rawIndex = index[name];
      if (rawIndex == null) {
        missing.add(name);
        continue;
      }
      if (rawIndex < 0 || rawIndex >= landmarks.length) {
        missing.add(name);
        continue;
      }
      final point = landmarks[rawIndex];
      if (!point.isFinite) {
        invalid.add('$name: point must contain two finite coordinates');
        continue;
      }
      points[name] = point;
    }

    return _ResolvedPoints(points: points, missing: missing, invalid: invalid);
  }

  static String _missingDetail(
    List<String> missing,
    Set<String> missingNotes,
  ) {
    // The Python notes map is empty in this project, but keep the same shape.
    return missing.map((name) => name).join(', ');
  }
}

class _ResolvedPoints {
  const _ResolvedPoints({
    required this.points,
    required this.missing,
    required this.invalid,
  });

  final Map<String, Point2> points;
  final List<String> missing;
  final List<String> invalid;
}
