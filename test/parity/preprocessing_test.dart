import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:odf_ai/features/ai_analysis/data/image_decoder.dart';
import 'package:odf_ai/features/ai_analysis/data/image_preprocessor.dart';

import 'parity_utils.dart';

void main() {
  final manifest = loadManifest();
  final cases = (manifest['cases'] as List).cast<Map<String, dynamic>>();

  test('Pillow-compatible resize and normalisation match Python', () async {
    final failures = <String>[];
    for (final entry in cases) {
      final id = entry['id'] as String;
      final decoded = await ImageDecoder.decodeFile(
        repoPath(entry['source'] as String),
      );
      final preprocessed = ImagePreprocessor.preprocess(
        decoded,
        mirror: entry['mirror'] as bool,
        cropForModel: false,
      );

      final rgbHash = fnv1a32(preprocessed.resizedRgb);
      if (rgbHash != entry['resized_rgb_fnv1a32']) {
        failures.add(
          '$id resized RGB hash $rgbHash != '
          '${entry['resized_rgb_fnv1a32']}',
        );
        final rgbFile = entry['resized_rgb_file'] as String?;
        if (rgbFile != null) {
          final expected = File(
            repoPath('test/parity/fixtures/$rgbFile'),
          ).readAsBytesSync();
          final actual = preprocessed.resizedRgb;
          var differing = 0;
          var maxDiff = 0;
          for (var i = 0; i < expected.length && i < actual.length; i++) {
            final diff = (expected[i] - actual[i]).abs();
            if (diff != 0) differing++;
            if (diff > maxDiff) maxDiff = diff;
          }
          failures.add('  $id differing bytes: $differing, max diff: $maxDiff');
        }
      }

      final tensorHash = fnv1a32(float32Bytes(preprocessed.tensor));
      if (tensorHash != entry['tensor_fnv1a32']) {
        failures.add(
          '$id tensor hash $tensorHash != ${entry['tensor_fnv1a32']}',
        );
        final expectedSamples = (entry['tensor_samples'] as List)
            .map((value) => (value as num).toDouble())
            .toList();
        final actualSamples = sampleValues(preprocessed.tensor, 16);
        for (var i = 0; i < expectedSamples.length; i++) {
          final diff = (expectedSamples[i] - actualSamples[i]).abs();
          if (diff > 1e-6) {
            failures.add(
              '  sample $i: expected ${expectedSamples[i]}, '
              'actual ${actualSamples[i]} (diff $diff)',
            );
          }
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('full resized RGB files match byte for byte', () async {
    final failures = <String>[];
    for (final entry in cases) {
      final rgbFile = entry['resized_rgb_file'] as String?;
      if (rgbFile == null) continue;
      final id = entry['id'] as String;
      final expected = File(
        repoPath('test/parity/fixtures/$rgbFile'),
      ).readAsBytesSync();
      final decoded = await ImageDecoder.decodeFile(
        repoPath(entry['source'] as String),
      );
      final preprocessed = ImagePreprocessor.preprocess(
        decoded,
        mirror: entry['mirror'] as bool,
        cropForModel: false,
      );
      final actual = preprocessed.resizedRgb;
      if (actual.length != expected.length) {
        failures.add('$id length ${actual.length} != ${expected.length}');
        continue;
      }
      var differing = 0;
      var maxDiff = 0;
      for (var i = 0; i < expected.length; i++) {
        final diff = (expected[i] - actual[i]).abs();
        if (diff != 0) differing++;
        if (diff > maxDiff) maxDiff = diff;
      }
      if (differing != 0) {
        failures.add('$id differing bytes: $differing, max diff: $maxDiff');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test(
    'default model preprocessing uses the full image resize contract',
    () async {
      final decoded = await ImageDecoder.decodeFile(
        repoPath('assets/images/radiograph.png'),
      );
      final preprocessed = ImagePreprocessor.preprocess(decoded);
      expect(preprocessed.width, 768);
      expect(preprocessed.height, 768);
      expect(preprocessed.cropLeft, 0);
      expect(preprocessed.cropTop, 0);
      expect(preprocessed.scaleX, 1);
      expect(preprocessed.scaleY, 1);
      expect(preprocessed.resizedRgb.length, 768 * 768 * 3);
    },
  );

  test('optional crop mode produces a centered 768x768 model frame', () async {
    final decoded = await ImageDecoder.decodeFile(
      repoPath('assets/images/radiograph.png'),
    );
    final preprocessed = ImagePreprocessor.preprocess(
      decoded,
      cropForModel: true,
    );
    expect(preprocessed.width, 768);
    expect(preprocessed.height, 768);
    expect(preprocessed.resizedRgb.length, 768 * 768 * 3);
  });

  test('decoded image dimensions match Python', () async {
    for (final entry in cases) {
      final decoded = await ImageDecoder.decodeFile(
        repoPath(entry['source'] as String),
      );
      expect(decoded.width, entry['width'], reason: '${entry['id']} width');
      expect(decoded.height, entry['height'], reason: '${entry['id']} height');
    }
  });
}
