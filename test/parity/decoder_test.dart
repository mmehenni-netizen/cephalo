import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:odf_ai/features/ai_analysis/data/geometry.dart';
import 'package:odf_ai/features/ai_analysis/data/landmark_decoder.dart';

import 'parity_utils.dart';

Float32List _readFloat32(String path) {
  final bytes = File(path).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final values = Float32List(bytes.length ~/ 4);
  for (var i = 0; i < values.length; i++) {
    values[i] = data.getFloat32(i * 4, Endian.little);
  }
  return values;
}

void main() {
  final manifest = loadManifest();
  final cases = (manifest['cases'] as List)
      .cast<Map<String, dynamic>>()
      .where((entry) => entry['heatmap_file'] != null)
      .toList();

  test('heatmap argmax decoding matches Python postprocess', () {
    expect(cases, isNotEmpty);
    final failures = <String>[];
    for (final entry in cases) {
      final id = entry['id'] as String;
      final heatmaps = _readFloat32(
        repoPath('test/parity/fixtures/${entry['heatmap_file']}'),
      );
      final points = LandmarkDecoder.decodeHeatmaps(
        heatmaps: heatmaps,
        originalWidth: entry['width'] as int,
        originalHeight: entry['height'] as int,
        mirrored: entry['mirror'] as bool,
      );
      final expected = (entry['landmarks'] as List).cast<Map<String, dynamic>>();
      for (var i = 0; i < expected.length; i++) {
        final ex = (expected[i]['x'] as num).toDouble();
        final ey = (expected[i]['y'] as num).toDouble();
        final dx = (points[i].x - ex).abs();
        final dy = (points[i].y - ey).abs();
        if (dx > 0.01 || dy > 0.01) {
          failures.add('$id landmark $i: expected ($ex, $ey), '
              'got (${points[i].x}, ${points[i].y})');
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
