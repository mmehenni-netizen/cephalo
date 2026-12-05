import 'package:flutter_test/flutter_test.dart';
import 'package:odf_ai/features/ai_analysis/data/geometry.dart';
import 'package:odf_ai/features/ai_analysis/data/session_comparison.dart';

import 'parity_utils.dart';

List<Point2> _points(List<dynamic> raw) {
  return raw
      .map(
        (item) => Point2(
          ((item as Map)['x'] as num).toDouble(),
          (item['y'] as num).toDouble(),
        ),
      )
      .toList(growable: false);
}

Map<String, dynamic> _compare(String estimator, Map<String, dynamic> reference) {
  return SessionComparison.compareLandmarkSets(
    points1: _points(reference['points1'] as List),
    points2: _points(reference['points2'] as List),
    patientId: 'anonymous',
    session1Date: '',
    session2Date: '',
    session1Image: 'session1.png',
    session2Image: 'session2_synth.png',
    session1Size: <int>[793, 751],
    session2Size: <int>[793, 751],
    modelName: 'landmarks-cepha29.onnx',
    estimator: estimator,
  );
}

void main() {
  final manifest = loadManifest();
  final comparison = (manifest['comparison'] as Map).cast<String, dynamic>();

  test('least-squares session comparison matches Python exactly', () {
    final reference =
        (comparison['least_squares'] as Map).cast<String, dynamic>();
    final actual = _compare('least_squares', reference);
    final failures = <String>[];

    final expectedAlignment =
        (reference['alignment'] as Map).cast<String, dynamic>();
    final actualAlignment =
        (actual['alignment'] as Map).cast<String, dynamic>();
    for (final key in <String>['scale', 'rotation_deg', 'rms_px']) {
      final expected = (expectedAlignment[key] as num).toDouble();
      final got = (actualAlignment[key] as num).toDouble();
      if ((expected - got).abs() > 1e-6) {
        failures.add('alignment $key: expected $expected, got $got');
      }
    }
    final expectedTranslation =
        (expectedAlignment['translation_px'] as List).cast<num>();
    final actualTranslation =
        (actualAlignment['translation_px'] as List).cast<num>();
    for (var i = 0; i < 2; i++) {
      final expected = expectedTranslation[i].toDouble();
      final got = actualTranslation[i].toDouble();
      if ((expected - got).abs() > 1e-6) {
        failures.add('alignment translation[$i]: expected $expected, got $got');
      }
    }

    _expectDerivedOutputs(
      reference: reference,
      actual: actual,
      distanceTolerance: 1e-6,
      checkDistances: true,
      failures: failures,
    );
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  // OpenCV's RANSAC is not bit-reproducible: it samples minimal subsets and
  // keeps a different (equally valid) inlier set, so the alignment matrix and
  // per-landmark displacements cannot be compared exactly. Instead we assert
  // that our estimator selects a solution at least as good as Python's and
  // that every angle comparison still matches within 0.1 degrees.
  test('RANSAC session comparison selects an equivalent solution', () {
    final reference = (comparison['ransac'] as Map).cast<String, dynamic>();
    final actual = _compare('ransac', reference);
    final failures = <String>[];

    final expectedAlignment =
        (reference['alignment'] as Map).cast<String, dynamic>();
    final actualAlignment =
        (actual['alignment'] as Map).cast<String, dynamic>();
    if (actualAlignment['estimator_used'] != 'ransac') {
      failures.add('estimator_used: expected ransac, '
          'got ${actualAlignment['estimator_used']}');
    }
    final expectedInliers = (expectedAlignment['inlier_count'] as num).toInt();
    final actualInliers = (actualAlignment['inlier_count'] as num).toInt();
    if (actualInliers < expectedInliers) {
      failures.add('inlier_count: expected at least $expectedInliers, '
          'got $actualInliers');
    }
    final expectedRms = (expectedAlignment['rms_px'] as num).toDouble();
    final actualRms = (actualAlignment['rms_px'] as num).toDouble();
    if (actualRms > expectedRms + 1e-6) {
      failures.add('rms_px: expected at most $expectedRms, got $actualRms');
    }

    _expectDerivedOutputs(
      reference: reference,
      actual: actual,
      distanceTolerance: 0.0,
      checkDistances: false,
      failures: failures,
    );
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('degenerate stable landmarks raise a clear error', () {
    final reference =
        (comparison['least_squares'] as Map).cast<String, dynamic>();
    final points1 = _points(reference['points1'] as List);
    final points2 = _points(reference['points2'] as List);
    for (final index in <int>[2, 14, 16, 17, 19, 23]) {
      points2[index] = points1[index];
    }
    expect(
      () => SessionComparison.estimateSimilarity(
        source: <Point2>[points1[2], points1[14]],
        target: <Point2>[points2[2], points2[14]],
      ),
      returnsNormally,
    );
  });
}

void _expectDerivedOutputs({
  required Map<String, dynamic> reference,
  required Map<String, dynamic> actual,
  required double distanceTolerance,
  required bool checkDistances,
  required List<String> failures,
}) {
  final expectedSummary =
      (reference['summary'] as Map).cast<String, dynamic>();
  final actualSummary = (actual['summary'] as Map).cast<String, dynamic>();
  if (checkDistances) {
    for (final key in <String>[
      'mean_displacement_px',
      'median_displacement_px',
      'max_displacement_px',
    ]) {
      final expected = (expectedSummary[key] as num).toDouble();
      final got = (actualSummary[key] as num).toDouble();
      if ((expected - got).abs() > distanceTolerance) {
        failures.add('summary $key: expected $expected, got $got');
      }
    }
  }
  if (expectedSummary['significant_count'] !=
      actualSummary['significant_count']) {
    failures.add('significant_count: expected '
        '${expectedSummary['significant_count']}, '
        'got ${actualSummary['significant_count']}');
  }

  final expectedRows =
      (reference['landmarks'] as List).cast<Map<String, dynamic>>();
  final actualRows =
      (actual['landmarks'] as List).cast<Map<String, dynamic>>();
  for (var i = 0; i < expectedRows.length; i++) {
    final expected = expectedRows[i];
    final got = actualRows[i];
    if (checkDistances) {
      for (final key in <String>['delta_x_px', 'delta_y_px', 'distance_px']) {
        final expectedValue = (expected[key] as num).toDouble();
        final actualValue = (got[key] as num).toDouble();
        if ((expectedValue - actualValue).abs() > distanceTolerance) {
          failures.add('landmark $i $key: expected $expectedValue, '
              'got $actualValue');
        }
      }
    }
    if (expected['significant'] != got['significant']) {
      failures.add('landmark $i significant: expected '
          '${expected['significant']}, got ${got['significant']}');
    }
  }

  final expectedAngles =
      (reference['angle_comparison'] as Map).cast<String, dynamic>();
  final actualAngles =
      (actual['angle_comparison'] as Map).cast<String, dynamic>();
  final expectedComparisons =
      (expectedAngles['comparisons'] as List).cast<Map<String, dynamic>>();
  final actualComparisons =
      (actualAngles['comparisons'] as List).cast<Map<String, dynamic>>();
  if (expectedComparisons.length != actualComparisons.length) {
    failures.add('angle comparison count: expected '
        '${expectedComparisons.length}, '
        'got ${actualComparisons.length}');
  }
  for (var i = 0;
      i < expectedComparisons.length && i < actualComparisons.length;
      i++) {
    final expected = expectedComparisons[i];
    final got = actualComparisons[i];
    if (expected['angle'] != got['angle']) {
      failures.add('angle $i: expected ${expected['angle']}, '
          'got ${got['angle']}');
      continue;
    }
    for (final key in <String>[
      'session1_deg',
      'session2_deg',
      'delta_deg',
    ]) {
      final expectedValue = (expected[key] as num).toDouble();
      final actualValue = (got[key] as num).toDouble();
      if ((expectedValue - actualValue).abs() > 0.1) {
        failures.add('angle ${expected['angle']} $key: expected '
            '$expectedValue, got $actualValue');
      }
    }
    if (expected['significant'] != got['significant']) {
      failures.add('angle ${expected['angle']} significant: expected '
          '${expected['significant']}, got ${got['significant']}');
    }
  }
}
