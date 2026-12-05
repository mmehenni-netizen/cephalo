import 'dart:ui';

import 'analysis_step.dart';
import 'image_selection.dart';

/// In-memory snapshot allowing a draft analysis session to be resumed.
class DraftAnalysisWorkspace {
  const DraftAnalysisWorkspace({
    required this.sessionId,
    required this.patientId,
    required this.image,
    required this.step,
    required this.landmarks,
    required this.initialLandmarks,
    required this.mmPerPixel,
    required this.detectionCompleted,
  });

  final String sessionId;
  final String patientId;
  final PickedImage image;
  final AnalysisStep step;
  final List<Offset> landmarks;
  final List<Offset> initialLandmarks;
  final double? mmPerPixel;
  final bool detectionCompleted;
}
