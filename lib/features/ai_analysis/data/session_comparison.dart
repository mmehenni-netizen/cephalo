import 'dart:math' as math;

import 'analysis_config.dart';
import 'analysis_result.dart';
import 'angle_calculator.dart';
import 'geometry.dart';

/// Pure-Dart session comparison, ported from `ceph_landmarks.compare`.
///
/// This file deliberately has no Flutter imports so it can be exercised by
/// parity tests without a device. The desktop comparison service supplies
/// on-device landmarks and delegates all alignment and measurement math here.
class SessionComparison {
  SessionComparison._();

  static Map<String, dynamic> compareLandmarkSets({
    required List<Point2> points1,
    required List<Point2> points2,
    required String patientId,
    required String session1Date,
    required String session2Date,
    required String session1Image,
    required String session2Image,
    required List<int> session1Size,
    required List<int> session2Size,
    required String modelName,
    double? mmPerPixel,
    String calibrationSource = 'missing',
    String estimator = 'ransac',
    List<int> stableIndices = kStableIndices,
    double ransacThresholdPx = 5.0,
    int minInliers = 3,
    double angleSignificanceDeg = kAngleSignificanceDeg,
  }) {
    if (points1.length != points2.length) {
      throw const SessionComparisonException(
        'Landmark arrays have different shapes.',
      );
    }
    if (points1.length != kLandmarkCount) {
      throw SessionComparisonException(
        'Expected $kLandmarkCount landmarks per session, got '
        '${points1.length}.',
      );
    }

    final useMm = mmPerPixel != null;
    final threshold = useMm ? kThresholdMm : kThresholdPx;
    final alignment = estimateSimilarity(
      source: stableIndices.map((index) => points2[index]).toList(),
      target: stableIndices.map((index) => points1[index]).toList(),
      estimator: estimator,
      ransacThresholdPx: ransacThresholdPx,
      minInliers: minInliers,
    );

    final aligned2 = applySimilarity(alignment.matrix, points2);
    final session1Angles = AngleCalculator.compute(points1);
    final session2Angles = AngleCalculator.compute(aligned2);
    final angleComparison = compareAngles(
      session1Angles,
      session2Angles,
      significanceDeg: angleSignificanceDeg,
    );

    final delta = <Point2>[
      for (var i = 0; i < points1.length; i++) aligned2[i] - points1[i],
    ];
    final distancePx = <double>[
      for (var i = 0; i < points1.length; i++)
        points1[i].distanceTo(aligned2[i]),
    ];
    final distanceMm = useMm
        ? distancePx.map((value) => value * mmPerPixel).toList(growable: false)
        : null;
    final significant = <bool>[
      for (var i = 0; i < distancePx.length; i++)
        distanceMm != null
            ? distanceMm[i] > threshold
            : distancePx[i] > threshold,
    ];

    final landmarkRows = <Map<String, dynamic>>[];
    for (var i = 0; i < points1.length; i++) {
      landmarkRows.add(<String, dynamic>{
        'index': i,
        'name': kLandmarkNames[i],
        'session1': <String, double>{'x': points1[i].x, 'y': points1[i].y},
        'session2_raw': <String, double>{'x': points2[i].x, 'y': points2[i].y},
        'session2_aligned': <String, double>{
          'x': aligned2[i].x,
          'y': aligned2[i].y,
        },
        'delta_x_px': delta[i].x,
        'delta_y_px': delta[i].y,
        'distance_px': distancePx[i],
        'distance_mm': distanceMm?[i],
        'significant': significant[i],
        'stable_reference': stableIndices.contains(i),
      });
    }

    final significantLandmarks = <Map<String, dynamic>>[
      for (var i = 0; i < significant.length; i++)
        if (significant[i])
          <String, dynamic>{'index': i, 'name': kLandmarkNames[i]},
    ];

    final summary = <String, dynamic>{
      'mean_displacement_px': _mean(distancePx),
      'median_displacement_px': _median(distancePx),
      'max_displacement_px': distancePx.reduce(math.max),
      'mean_displacement_mm': distanceMm == null ? null : _mean(distanceMm),
      'median_displacement_mm': distanceMm == null ? null : _median(distanceMm),
      'max_displacement_mm': distanceMm?.reduce(math.max),
      'threshold_value': threshold,
      'threshold_unit': useMm ? 'mm' : 'px',
      'significant_count': significant.where((value) => value).length,
      'significant_landmarks': significantLandmarks,
      'calibration_missing': !useMm,
    };

    final session1AnglePayload = _anglePayload(
      session1Angles,
      'session1 aligned pixel frame',
    );
    final session2AnglePayload = _anglePayload(
      session2Angles,
      'session1 aligned pixel frame',
    );

    return <String, dynamic>{
      'schema_version': '1.0',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'patient_id': patientId.trim().isEmpty ? 'anonymous' : patientId.trim(),
      'model_revision': kModelRevision,
      'session1': <String, dynamic>{
        'date': session1Date,
        'image': session1Image,
        'image_size_wh': session1Size,
      },
      'session2': <String, dynamic>{
        'date': session2Date,
        'image': session2Image,
        'image_size_wh': session2Size,
      },
      'model': <String, dynamic>{
        'requested': 'cepha29',
        'id': 'cepha29_fp32',
        'name': modelName,
        'revision': kModelRevision,
        'registry': <String, dynamic>{
          'repo_id': kModelRepo,
          'revision': kModelRevision,
          'license': kModelLicense,
        },
      },
      'landmark_names': kLandmarkNames,
      'landmark_index': kLandmarkIndex,
      'angle_normal_ranges': kNormalRanges,
      'angle_valid_ranges': kValidRanges,
      'geometry_validation': true,
      'angle_significance_deg': angleSignificanceDeg,
      'stable_idx': stableIndices,
      'stable_names': <String>[
        for (final index in stableIndices) kLandmarkNames[index],
      ],
      'calibration': <String, dynamic>{
        'available': useMm,
        'mm_per_pixel': useMm ? mmPerPixel : null,
        'source': useMm ? calibrationSource : 'missing',
        'warning': useMm
            ? null
            : 'No pixel-to-mm calibration supplied; distances are in pixels '
                  'only.',
        'frame': useMm ? 'session1 aligned pixel frame' : null,
      },
      'threshold': <String, dynamic>{
        'value': threshold,
        'unit': useMm ? 'mm' : 'px',
      },
      'alignment': alignment.toJson(),
      'landmarks': landmarkRows,
      'summary': summary,
      'angles': <String, dynamic>{
        'session1': session1AnglePayload,
        'session2': session2AnglePayload,
      },
      'angle_comparison': angleComparison,
    };
  }

  static Map<String, dynamic> _anglePayload(
    AngleComputation computation,
    String coordinateFrame,
  ) {
    return <String, dynamic>{
      'angles': computation.angles,
      'warnings': computation.warnings
          .map((warning) => warning.toJson())
          .toList(growable: false),
      'landmark_index': computation.usedIndex,
      'coordinate_frame': coordinateFrame,
      'quality': <String, dynamic>{
        'geometry_validation': true,
        'incisor_geometry': computation.geometry.toJson(),
      },
    };
  }

  static Map<String, dynamic> compareAngles(
    AngleComputation first,
    AngleComputation second, {
    double significanceDeg = kAngleSignificanceDeg,
  }) {
    final comparisons = <Map<String, dynamic>>[];
    final warnings = <AnalysisWarning>[...first.warnings, ...second.warnings];

    for (final angle in kAngleOrder) {
      final firstValue = first.angles[angle];
      final secondValue = second.angles[angle];
      if (firstValue == null || secondValue == null) {
        final reasons = <String>[];
        if (firstValue == null) {
          reasons.add(_sessionWarning(first.warnings, angle, 'session1'));
        }
        if (secondValue == null) {
          reasons.add(_sessionWarning(second.warnings, angle, 'session2'));
        }
        warnings.add(
          AnalysisWarning(
            angle: angle,
            reason: 'skipped comparison; ${reasons.join('; ')}',
          ),
        );
        continue;
      }

      final delta = secondValue - firstValue;
      comparisons.add(<String, dynamic>{
        'angle': angle,
        'session1_deg': Geometry.roundOne(firstValue),
        'session2_deg': Geometry.roundOne(secondValue),
        'delta_deg': Geometry.roundOne(delta),
        'normal_range_deg': kNormalRanges[angle],
        'significant': delta.abs() > significanceDeg,
        'formula': kAngleFormulas[angle],
      });
    }

    return <String, dynamic>{
      'comparisons': comparisons,
      'warnings': warnings
          .map((warning) => warning.toJson())
          .toList(growable: false),
      'significance_threshold_deg': significanceDeg,
      'significant_count': comparisons
          .where((item) => item['significant'] == true)
          .length,
      'coordinate_frame': 'session1 aligned pixel frame',
    };
  }

  static String _sessionWarning(
    List<AnalysisWarning> warnings,
    String angle,
    String label,
  ) {
    for (final warning in warnings) {
      if (warning.angle == angle) {
        return '$label: ${warning.reason}';
      }
    }
    return '$label: value unavailable';
  }

  static SimilarityAlignment estimateSimilarity({
    required List<Point2> source,
    required List<Point2> target,
    String estimator = 'ransac',
    double ransacThresholdPx = 5.0,
    int minInliers = 3,
  }) {
    if (source.length != target.length) {
      throw const SessionComparisonException(
        'Source and target stable landmark sets must have the same shape.',
      );
    }
    if (source.length < 2) {
      throw const SessionComparisonException(
        'At least two stable landmarks are required.',
      );
    }

    final requested = estimator.toLowerCase();
    final effectiveMin = math.min(math.max(2, minInliers), source.length);

    if (requested == 'least_squares') {
      return _finishAlignment(
        leastSquaresSimilarity(source, target),
        source,
        target,
        estimatorRequested: requested,
        estimatorUsed: 'least_squares',
        inlierMask: List<bool>.filled(source.length, true),
      );
    }

    SimilarityMatrix? best;
    List<bool>? bestMask;
    var bestCount = -1;
    var bestRms = double.infinity;

    for (var i = 0; i < source.length; i++) {
      for (var j = i + 1; j < source.length; j++) {
        final candidate = _similarityFromTwoPoints(
          source[i],
          source[j],
          target[i],
          target[j],
        );
        if (candidate == null) continue;
        final residuals = _residuals(candidate, source, target);
        final mask = <bool>[
          for (final residual in residuals) residual <= ransacThresholdPx,
        ];
        final count = mask.where((value) => value).length;
        if (count == 0) continue;
        final inlierRms = _rms(<double>[
          for (var k = 0; k < residuals.length; k++)
            if (mask[k]) residuals[k],
        ]);
        if (count > bestCount || (count == bestCount && inlierRms < bestRms)) {
          best = candidate;
          bestMask = mask;
          bestCount = count;
          bestRms = inlierRms;
        }
      }
    }

    if (best == null || bestCount < effectiveMin || bestMask == null) {
      return _finishAlignment(
        leastSquaresSimilarity(source, target),
        source,
        target,
        estimatorRequested: requested,
        estimatorUsed: 'least_squares',
        inlierMask: List<bool>.filled(source.length, true),
      );
    }

    final inlierSource = <Point2>[];
    final inlierTarget = <Point2>[];
    for (var i = 0; i < source.length; i++) {
      if (bestMask[i]) {
        inlierSource.add(source[i]);
        inlierTarget.add(target[i]);
      }
    }

    final refined = leastSquaresSimilarity(inlierSource, inlierTarget);
    final refinedResiduals = _residuals(refined, source, target);
    final refinedMask = <bool>[
      for (final residual in refinedResiduals) residual <= ransacThresholdPx,
    ];
    if (refinedMask.where((value) => value).length < effectiveMin) {
      return _finishAlignment(
        leastSquaresSimilarity(source, target),
        source,
        target,
        estimatorRequested: requested,
        estimatorUsed: 'least_squares',
        inlierMask: List<bool>.filled(source.length, true),
      );
    }

    return _finishAlignment(
      refined,
      source,
      target,
      estimatorRequested: requested,
      estimatorUsed: requested,
      inlierMask: refinedMask,
    );
  }

  static SimilarityAlignment _finishAlignment(
    SimilarityMatrix matrix,
    List<Point2> source,
    List<Point2> target, {
    required String estimatorRequested,
    required String estimatorUsed,
    required List<bool> inlierMask,
  }) {
    final residuals = _residuals(matrix, source, target);
    final scale = math.sqrt(matrix.m00 * matrix.m00 + matrix.m10 * matrix.m10);
    final rotation = math.atan2(matrix.m10, matrix.m00) * 180.0 / math.pi;
    return SimilarityAlignment(
      matrix: matrix,
      scale: scale,
      rotationDeg: rotation,
      translation: <double>[matrix.m02, matrix.m12],
      rmsPx: _rms(residuals),
      residualsPx: residuals,
      inlierIndices: <int>[
        for (var i = 0; i < inlierMask.length; i++)
          if (inlierMask[i]) i,
      ],
      inlierCount: inlierMask.where((value) => value).length,
      stableCount: source.length,
      estimatorRequested: estimatorRequested,
      estimatorUsed: estimatorUsed,
    );
  }

  static SimilarityMatrix leastSquaresSimilarity(
    List<Point2> source,
    List<Point2> target,
  ) {
    if (source.length != target.length || source.isEmpty) {
      throw const SessionComparisonException(
        'Similarity estimation requires matching non-empty point sets.',
      );
    }

    var sourceMeanX = 0.0;
    var sourceMeanY = 0.0;
    var targetMeanX = 0.0;
    var targetMeanY = 0.0;
    for (var i = 0; i < source.length; i++) {
      sourceMeanX += source[i].x;
      sourceMeanY += source[i].y;
      targetMeanX += target[i].x;
      targetMeanY += target[i].y;
    }
    final count = source.length.toDouble();
    sourceMeanX /= count;
    sourceMeanY /= count;
    targetMeanX /= count;
    targetMeanY /= count;

    var sumDot = 0.0;
    var sumCross = 0.0;
    var sumSquared = 0.0;
    for (var i = 0; i < source.length; i++) {
      final sx = source[i].x - sourceMeanX;
      final sy = source[i].y - sourceMeanY;
      final tx = target[i].x - targetMeanX;
      final ty = target[i].y - targetMeanY;
      sumDot += sx * tx + sy * ty;
      sumCross += sx * ty - sy * tx;
      sumSquared += sx * sx + sy * sy;
    }

    if (sumSquared <= 0.0) {
      throw const SessionComparisonException(
        'Stable landmark points are degenerate.',
      );
    }

    final real = sumDot / sumSquared;
    final imaginary = sumCross / sumSquared;
    final scale = math.sqrt(real * real + imaginary * imaginary);
    final cos = scale == 0.0 ? 1.0 : real / scale;
    final sin = scale == 0.0 ? 0.0 : imaginary / scale;
    final m00 = scale * cos;
    final m01 = -scale * sin;
    final m10 = scale * sin;
    final m11 = scale * cos;
    final m02 = targetMeanX - (m00 * sourceMeanX + m01 * sourceMeanY);
    final m12 = targetMeanY - (m10 * sourceMeanX + m11 * sourceMeanY);

    return SimilarityMatrix(
      m00: m00,
      m01: m01,
      m02: m02,
      m10: m10,
      m11: m11,
      m12: m12,
    );
  }

  static SimilarityMatrix? _similarityFromTwoPoints(
    Point2 sourceFirst,
    Point2 sourceSecond,
    Point2 targetFirst,
    Point2 targetSecond,
  ) {
    final sourceX = sourceSecond.x - sourceFirst.x;
    final sourceY = sourceSecond.y - sourceFirst.y;
    final targetX = targetSecond.x - targetFirst.x;
    final targetY = targetSecond.y - targetFirst.y;
    final sourceNorm = math.sqrt(sourceX * sourceX + sourceY * sourceY);
    final targetNorm = math.sqrt(targetX * targetX + targetY * targetY);
    if (sourceNorm == 0.0 || targetNorm == 0.0) return null;

    final scale = targetNorm / sourceNorm;
    final angle = math.atan2(targetY, targetX) - math.atan2(sourceY, sourceX);
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final m00 = scale * cos;
    final m01 = -scale * sin;
    final m10 = scale * sin;
    final m11 = scale * cos;
    final m02 = targetFirst.x - (m00 * sourceFirst.x + m01 * sourceFirst.y);
    final m12 = targetFirst.y - (m10 * sourceFirst.x + m11 * sourceFirst.y);
    return SimilarityMatrix(
      m00: m00,
      m01: m01,
      m02: m02,
      m10: m10,
      m11: m11,
      m12: m12,
    );
  }

  static List<Point2> applySimilarity(
    SimilarityMatrix matrix,
    List<Point2> points,
  ) {
    return <Point2>[
      for (final point in points)
        Point2(
          matrix.m00 * point.x + matrix.m01 * point.y + matrix.m02,
          matrix.m10 * point.x + matrix.m11 * point.y + matrix.m12,
        ),
    ];
  }

  static List<double> _residuals(
    SimilarityMatrix matrix,
    List<Point2> source,
    List<Point2> target,
  ) {
    final residuals = <double>[];
    for (var i = 0; i < source.length; i++) {
      final x =
          matrix.m00 * source[i].x + matrix.m01 * source[i].y + matrix.m02;
      final y =
          matrix.m10 * source[i].x + matrix.m11 * source[i].y + matrix.m12;
      final dx = x - target[i].x;
      final dy = y - target[i].y;
      residuals.add(math.sqrt(dx * dx + dy * dy));
    }
    return residuals;
  }

  static double _rms(List<double> values) {
    if (values.isEmpty) return 0.0;
    var sum = 0.0;
    for (final value in values) {
      sum += value * value;
    }
    return math.sqrt(sum / values.length);
  }

  static double _mean(List<double> values) {
    if (values.isEmpty) return 0.0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  static double _median(List<double> values) {
    if (values.isEmpty) return 0.0;
    final sorted = List<double>.from(values)..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2.0;
  }
}

class SimilarityMatrix {
  const SimilarityMatrix({
    required this.m00,
    required this.m01,
    required this.m02,
    required this.m10,
    required this.m11,
    required this.m12,
  });

  final double m00;
  final double m01;
  final double m02;
  final double m10;
  final double m11;
  final double m12;

  List<List<double>> toList() => <List<double>>[
    <double>[m00, m01, m02],
    <double>[m10, m11, m12],
  ];
}

class SimilarityAlignment {
  const SimilarityAlignment({
    required this.matrix,
    required this.scale,
    required this.rotationDeg,
    required this.translation,
    required this.rmsPx,
    required this.residualsPx,
    required this.inlierIndices,
    required this.inlierCount,
    required this.stableCount,
    required this.estimatorRequested,
    required this.estimatorUsed,
  });

  final SimilarityMatrix matrix;
  final double scale;
  final double rotationDeg;
  final List<double> translation;
  final double rmsPx;
  final List<double> residualsPx;
  final List<int> inlierIndices;
  final int inlierCount;
  final int stableCount;
  final String estimatorRequested;
  final String estimatorUsed;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'matrix': matrix.toList(),
    'scale': scale,
    'rotation_deg': rotationDeg,
    'translation_px': translation,
    'rms_px': rmsPx,
    'residuals_px': residualsPx,
    'inlier_indices': inlierIndices,
    'inlier_count': inlierCount,
    'stable_count': stableCount,
    'estimator_requested': estimatorRequested,
    'estimator_used': estimatorUsed,
  };
}

class SessionComparisonException implements Exception {
  const SessionComparisonException(this.message);

  final String message;

  @override
  String toString() => message;
}
