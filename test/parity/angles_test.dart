import 'package:flutter_test/flutter_test.dart';
import 'package:odf_ai/features/ai_analysis/data/angle_calculator.dart';
import 'package:odf_ai/features/ai_analysis/data/geometry.dart';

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

String _warningKey(Map<String, dynamic> warning) {
  return '${warning['angle']}|${warning['reason']}';
}

void main() {
  final manifest = loadManifest();
  final cases = <Map<String, dynamic>>[
    ...(manifest['cases'] as List).cast<Map<String, dynamic>>(),
    ...(manifest['synthetic_cases'] as List).cast<Map<String, dynamic>>(),
  ];

  test('roundOne matches Python round(value, 1)', () {
    final cases = <double, double>{
      0.25: 0.2,
      0.35: 0.3,
      1.25: 1.2,
      1.35: 1.4,
      2.5: 2.5,
      3.5: 3.5,
      -0.25: -0.2,
      -1.25: -1.2,
      2.675: 2.7,
      0.05: 0.1,
      0.15: 0.1,
      -0.05: -0.1,
      -0.15: -0.1,
      82.05: 82.0,
      82.15: 82.2,
    };
    for (final entry in cases.entries) {
      expect(
        Geometry.roundOne(entry.key),
        entry.value,
        reason: 'roundOne(${entry.key})',
      );
    }
  });

  test('angles, geometry checks, and warnings match Python', () {
    final failures = <String>[];
    for (final entry in cases) {
      final id = entry['id'] as String;
      final points = _points(entry['landmarks'] as List);
      final computed = AngleCalculator.compute(points);
      final expectedAngles =
          (entry['angles'] as Map).cast<String, dynamic>();

      final expectedKeys = expectedAngles.keys.toList()..sort();
      final actualKeys = computed.angles.keys.toList()..sort();
      if (expectedKeys.join(',') != actualKeys.join(',')) {
        failures.add('$id angle keys: expected $expectedKeys, got $actualKeys');
      }

      for (final code in expectedKeys) {
        final expected = (expectedAngles[code] as num).toDouble();
        final actual = computed.angles[code];
        if (actual == null) continue;
        final diff = (expected - actual).abs();
        if (diff > 0.1) {
          failures.add('$id $code: expected $expected, got $actual '
              '(diff $diff)');
        }
      }

      final expectedWarnings = (entry['warnings'] as List)
          .cast<Map<String, dynamic>>()
          .map(_warningKey)
          .toList();
      final actualWarnings = computed.warnings
          .map((warning) => '${warning.angle}|${warning.reason}')
          .toList();
      if (expectedWarnings.join('\n') != actualWarnings.join('\n')) {
        failures.add('$id warnings:\n  expected $expectedWarnings\n'
            '  actual   $actualWarnings');
      }

      final expectedQuality =
          (entry['quality'] as Map).cast<String, dynamic>();
      final expectedGeometry =
          (expectedQuality['incisor_geometry'] as Map).cast<String, dynamic>();
      final actualGeometry = computed.geometry;
      final expectedFacing =
          (expectedGeometry['facing_sign'] as num).toDouble();
      if (actualGeometry.facingSign != expectedFacing) {
        failures.add('$id facing: expected $expectedFacing, '
            'got ${actualGeometry.facingSign}');
      }
      if (actualGeometry.upperValid != expectedGeometry['upper_valid']) {
        failures.add('$id upper_valid: expected '
            '${expectedGeometry['upper_valid']}, '
            'got ${actualGeometry.upperValid}');
      }
      if (actualGeometry.lowerValid != expectedGeometry['lower_valid']) {
        failures.add('$id lower_valid: expected '
            '${expectedGeometry['lower_valid']}, '
            'got ${actualGeometry.lowerValid}');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
