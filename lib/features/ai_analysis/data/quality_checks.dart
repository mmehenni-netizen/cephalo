import 'analysis_config.dart';
import 'analysis_result.dart';
import 'geometry.dart';

/// Geometry and value checks copied from `ceph_landmarks.validation`.
class QualityChecks {
  QualityChecks._();

  static IncisorGeometry incisorOrientation(
    List<Point2> landmarks, {
    Map<String, int> index = kLandmarkIndex,
    Set<String> missingNotes = const <String>{},
  }) {
    final facing = Geometry.facingSign(landmarks, index, missingNotes);
    final warnings = <String>[];

    (Point2, Point2)? resolve(String root, String tip) {
      final rootIndex = index[root];
      final tipIndex = index[tip];
      if (missingNotes.contains(root) ||
          missingNotes.contains(tip) ||
          rootIndex == null ||
          tipIndex == null ||
          rootIndex < 0 ||
          tipIndex < 0 ||
          rootIndex >= landmarks.length ||
          tipIndex >= landmarks.length) {
        return null;
      }
      var rootPoint = landmarks[rootIndex];
      var tipPoint = landmarks[tipIndex];
      if (!rootPoint.isFinite || !tipPoint.isFinite) return null;
      if (facing < 0) {
        rootPoint = Point2(-rootPoint.x, rootPoint.y);
        tipPoint = Point2(-tipPoint.x, tipPoint.y);
      }
      return (rootPoint, tipPoint);
    }

    bool? upperValid;
    final upper = resolve('U1_root', 'U1');
    if (upper != null) {
      final (apex, tip) = upper;
      upperValid = tip.x > apex.x && tip.y > apex.y;
      if (!upperValid) {
        warnings.add(
          'upper incisor tip is not anterior and inferior to its apex',
        );
      }
    }

    bool? lowerValid;
    final lower = resolve('L1_root', 'L1');
    if (lower != null) {
      final (apex, tip) = lower;
      lowerValid = tip.x > apex.x && tip.y < apex.y;
      if (!lowerValid) {
        warnings.add(
          'lower incisor tip is not anterior and superior to its apex',
        );
      }
    }

    return IncisorGeometry(
      facingSign: facing,
      upperValid: upperValid,
      lowerValid: lowerValid,
      warnings: warnings,
    );
  }

  static List<AnalysisWarning> angleRangeWarnings(
    Map<String, double> angles, {
    Map<String, List<double>> validRanges = kValidRanges,
  }) {
    final warnings = <AnalysisWarning>[];
    for (final entry in angles.entries) {
      final range = validRanges[entry.key];
      if (range == null || range.length != 2) continue;
      final low = range[0];
      final high = range[1];
      final value = entry.value;
      if (!(low <= value && value <= high)) {
        warnings.add(
          AnalysisWarning(
            angle: entry.key,
            reason:
                'value ${value.toStringAsFixed(1)} deg is outside broad sanity '
                'bounds ${Geometry.formatG(low)}..${Geometry.formatG(high)} deg',
          ),
        );
      }
    }
    return warnings;
  }
}
