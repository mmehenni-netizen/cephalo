import 'dart:typed_data';

import 'analysis_config.dart';
import 'geometry.dart';

/// Exact Dart port of `ceph_landmarks.inference.postprocess` for heatmaps.
class LandmarkDecoder {
  LandmarkDecoder._();

  static List<Point2> decodeHeatmaps({
    required Float32List heatmaps,
    required int originalWidth,
    required int originalHeight,
    int? inputWidth,
    int? inputHeight,
    int cropLeft = 0,
    int cropTop = 0,
    double scaleX = 1.0,
    double scaleY = 1.0,
    int landmarkCount = kLandmarkCount,
    int heatmapWidth = kHeatmapSize,
    int heatmapHeight = kHeatmapSize,
    bool mirrored = false,
  }) {
    final expected = landmarkCount * heatmapWidth * heatmapHeight;
    if (heatmaps.length != expected) {
      throw FormatException(
        'Unexpected heatmap tensor length ${heatmaps.length}; expected $expected.',
      );
    }
    if (originalWidth <= 0 || originalHeight <= 0) {
      throw ArgumentError('Original image dimensions must be positive.');
    }

    final points = <Point2>[];
    final plane = heatmapWidth * heatmapHeight;
    for (var landmark = 0; landmark < landmarkCount; landmark++) {
      final offset = landmark * plane;
      var bestIndex = 0;
      var bestValue = heatmaps[offset];
      for (var i = 1; i < plane; i++) {
        final value = heatmaps[offset + i];
        if (value > bestValue) {
          bestValue = value;
          bestIndex = i;
        }
      }
      final column = bestIndex % heatmapWidth;
      final row = bestIndex ~/ heatmapWidth;
      final frameWidth = inputWidth ?? originalWidth;
      final frameHeight = inputHeight ?? originalHeight;
      var x = column * (frameWidth / heatmapWidth);
      var y = row * (frameHeight / heatmapHeight);
      if (mirrored) {
        // The crop was made after mirroring the full source image.
        x = (originalWidth - 1) - ((cropLeft + x) / scaleX);
      } else {
        x = (cropLeft + x) / scaleX;
      }
      y = (cropTop + y) / scaleY;
      points.add(Point2(x, y));
    }
    return points;
  }
}
