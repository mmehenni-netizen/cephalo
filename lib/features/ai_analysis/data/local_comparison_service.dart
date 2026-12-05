import 'dart:io';

import 'package:odf_ai/features/patient_archive/data/patient_session.dart';

import 'cephalometry_service.dart';
import 'geometry.dart';
import 'session_comparison.dart';
import 'package:odf_ai/features/patient_archive/data/comparison_service.dart';

/// On-device two-session comparison.
///
/// The HTTP comparison endpoint is not used here: both radiographs are
/// analysed locally with the same ONNX pipeline, then the pure-Dart
/// [SessionComparison] implementation performs the alignment and deltas.
class LocalSessionComparisonService {
  const LocalSessionComparisonService({
    this.cephalometryService = const CephalometryService(),
  });

  final CephalometryService cephalometryService;

  Future<Map<String, dynamic>> compare(
    PatientSession first,
    PatientSession second,
    File firstFile,
    File secondFile,
  ) async {
    if (!await firstFile.exists() || !await secondFile.exists()) {
      throw const ComparisonException(
        'One of the session radiographs is missing.',
      );
    }

    final firstResult = await cephalometryService.analyze(
      imagePath: firstFile.path,
      widthPx: first.widthPx,
      heightPx: first.heightPx,
      mmPerPixel: first.mmPerPixel,
    );
    final secondResult = await cephalometryService.analyze(
      imagePath: secondFile.path,
      widthPx: second.widthPx,
      heightPx: second.heightPx,
      mmPerPixel: first.mmPerPixel,
    );

    final points1 = firstResult.landmarkPoints
        .map((point) => Point2(point.pixelX, point.pixelY))
        .toList(growable: false);
    final points2 = secondResult.landmarkPoints
        .map((point) => Point2(point.pixelX, point.pixelY))
        .toList(growable: false);

    return SessionComparison.compareLandmarkSets(
      points1: points1,
      points2: points2,
      patientId: first.patientId,
      session1Date: first.sessionDate,
      session2Date: second.sessionDate,
      session1Image: firstFile.path,
      session2Image: secondFile.path,
      session1Size: <int>[first.widthPx, first.heightPx],
      session2Size: <int>[second.widthPx, second.heightPx],
      modelName: firstResult.modelName,
      mmPerPixel: first.mmPerPixel,
      calibrationSource: first.mmPerPixel != null ? 'session' : 'missing',
    );
  }
}
