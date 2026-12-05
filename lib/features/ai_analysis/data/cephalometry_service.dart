import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'analysis_config.dart';
import 'analysis_data.dart';
import 'analysis_result.dart';
import 'angle_calculator.dart';
import 'dart_rag_agent.dart';
import 'geometry.dart';
import 'image_decoder.dart';
import 'image_preprocessor.dart';
import 'landmark_decoder.dart';
import 'onnx_session.dart';

export 'analysis_result.dart';

enum MirrorPolicy {
  /// Mirror only when the first inference says the patient faces left.
  auto,

  /// Always mirror before inference.
  always,

  /// Never mirror.
  never,
}

class CephalometryResult {
  const CephalometryResult({
    required this.landmarks,
    required this.measurements,
    required this.findings,
    required this.modelRevision,
    this.calibrationWarning,
    this.ragSummary,
    this.analysis,
    this.landmarkPoints = const <LandmarkPoint>[],
    this.angleMeasurements = const <AngleMeasurement>[],
    this.warnings = const <AnalysisWarning>[],
    this.modelName = kDefaultModelName,
    this.modelLicense = kModelLicense,
    this.calibration = const CalibrationInfo(available: false),
    this.mirroredForInference = false,
  });

  /// Normalised landmarks in the legacy `List<Offset>` shape used by the UI.
  final List<Offset> landmarks;

  final List<Measurement> measurements;
  final List<String> findings;
  final String modelRevision;
  final String? calibrationWarning;
  final String? ragSummary;

  final CephalometryAnalysis? analysis;
  final List<LandmarkPoint> landmarkPoints;
  final List<AngleMeasurement> angleMeasurements;
  final List<AnalysisWarning> warnings;
  final String modelName;
  final String modelLicense;
  final CalibrationInfo calibration;
  final bool mirroredForInference;
}

/// On-device cephalometry pipeline. No HTTP, no Python at runtime.
class CephalometryService {
  const CephalometryService({
    this.modelAsset = kDefaultModelAsset,
    this.modelFilePath,
    this.mirrorPolicy = MirrorPolicy.auto,
  });

  final String modelAsset;
  final String? modelFilePath;
  final MirrorPolicy mirrorPolicy;

  static final Map<String, Future<OnnxCephalometrySession>> _sessions =
      <String, Future<OnnxCephalometrySession>>{};

  Future<CephalometryResult> analyze({
    required String imagePath,
    required int widthPx,
    required int heightPx,
    double? mmPerPixel,
  }) async {
    if (kIsWeb) {
      throw const CephalometryException('AI analysis is unavailable on web.');
    }
    final file = File(imagePath);
    if (!await file.exists()) {
      throw const CephalometryException('The selected radiograph is missing.');
    }
    if (mmPerPixel != null && (!mmPerPixel.isFinite || mmPerPixel <= 0)) {
      throw const CephalometryException(
        'mm_per_pixel must be finite and greater than 0.',
      );
    }
    if (widthPx <= 0 || heightPx <= 0) {
      throw const CephalometryException(
        'The selected radiograph has invalid dimensions.',
      );
    }

    final DecodedImage decoded;
    try {
      decoded = await ImageDecoder.decodeFile(imagePath);
    } catch (error) {
      throw CephalometryException(
        'The selected radiograph could not be decoded: $error',
      );
    }
    if (decoded.width <= 0 || decoded.height <= 0) {
      throw const CephalometryException(
        'The selected radiograph has invalid dimensions.',
      );
    }

    final session = await _getSession();

    _InferenceOutput first;
    try {
      first = await _infer(
        session,
        decoded,
        mirror: mirrorPolicy == MirrorPolicy.always,
      );
    } catch (error) {
      throw CephalometryException('Model inference failed: $error');
    }

    var points = first.points;
    var mirrored = mirrorPolicy == MirrorPolicy.always;

    if (mirrorPolicy == MirrorPolicy.auto) {
      final facing = Geometry.facingSign(points, kLandmarkIndex);
      if (facing < 0) {
        try {
          final mirroredResult = await _infer(session, decoded, mirror: true);
          points = mirroredResult.points;
          mirrored = true;
        } catch (error) {
          throw CephalometryException('Model inference failed: $error');
        }
      }
    }

    if (points.length != kLandmarkCount) {
      throw CephalometryException(
        'The model returned ${points.length} landmarks; expected '
        '$kLandmarkCount.',
      );
    }

    final angleResult = AngleCalculator.compute(points);
    final landmarkPoints = <LandmarkPoint>[];
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      if (!point.isFinite) {
        throw CephalometryException(
          'The model returned an invalid landmark at index $i.',
        );
      }
      final normalisedX = (point.x / decoded.width).clamp(0.0, 1.0);
      final normalisedY = (point.y / decoded.height).clamp(0.0, 1.0);
      landmarkPoints.add(
        LandmarkPoint(
          index: i,
          name: kLandmarkNames[i],
          x: normalisedX,
          y: normalisedY,
          pixelX: point.x,
          pixelY: point.y,
        ),
      );
    }

    final angleMeasurements = <AngleMeasurement>[];
    final measurements = <Measurement>[];
    // Keep a row for every configured angle, including unavailable geometry.
    for (final code in kAngleOrder) {
      final entry = angleResult.angles[code];
      final normalRange = kNormalRanges[code];
      final formula = kAngleFormulas[code];
      final warning = angleResult.warnings
          .where((item) => item.angle == code)
          .firstOrNull;
      if (entry == null) {
        measurements.add(
          Measurement(
            icon: Icons.warning_amber_outlined,
            code: code,
            label: '$code Angle',
            value: 'Unavailable',
            unit: 'deg',
            detail: [
              'Equation: ${formula ?? 'not defined'}',
              'Inputs: ${(kAngleInputs[code] ?? const <String>[]).join(', ')}',
              warning?.reason ??
                  'Required landmark geometry was not available.',
            ].join(' · '),
          ),
        );
        continue;
      }
      angleMeasurements.add(
        AngleMeasurement(
          code: code,
          value: entry,
          rawValue: angleResult.rawAngles[code] ?? entry,
          normalRange: normalRange,
          formula: formula,
          landmarks: kAngleInputs[code] ?? const <String>[],
        ),
      );
      final detail = <String>[
        if (normalRange != null)
          'Reference: ${Geometry.formatG(normalRange[0])}–'
              '${Geometry.formatG(normalRange[1])}°',
        'Inputs: ${(kAngleInputs[code] ?? const <String>[]).join(', ')}',
        ?formula,
      ].join(' · ');
      measurements.add(
        Measurement(
          icon: Icons.architecture,
          code: code.toUpperCase(),
          label: '$code Angle',
          value: '${entry.toStringAsFixed(1)}°',
          unit: 'deg',
          detail: detail.isEmpty ? null : detail,
        ),
      );
    }

    final calibration = CalibrationInfo(
      available: mmPerPixel != null,
      mmPerPixel: mmPerPixel,
      warning: mmPerPixel == null
          ? 'No pixel-to-mm calibration supplied; spatial coordinates are in '
                'pixels only.'
          : null,
    );

    final modelName = modelFilePath != null
        ? modelFilePath!.split(RegExp(r'[/\\]')).last
        : kDefaultModelName;

    final analysis = CephalometryAnalysis(
      landmarks: List<LandmarkPoint>.unmodifiable(landmarkPoints),
      angles: List<AngleMeasurement>.unmodifiable(angleMeasurements),
      warnings: List<AnalysisWarning>.unmodifiable(angleResult.warnings),
      calibration: calibration,
      model: ModelInfo(
        name: modelName,
        revision: kModelRevision,
        repoId: kModelRepo,
        license: kModelLicense,
        path: modelFilePath,
      ),
      incisorGeometry: angleResult.geometry,
      imageWidth: decoded.width,
      imageHeight: decoded.height,
      mirroredForInference: mirrored,
    );

    final summaryMap = <String, dynamic>{
      'angles': <String, dynamic>{
        for (final code in kAngleOrder) code: angleResult.angles[code],
      },
      'warnings': angleResult.warnings
          .map(
            (warning) => <String, dynamic>{
              'angle': warning.angle,
              'reason': warning.reason,
            },
          )
          .toList(growable: false),
      'normal_ranges': kNormalRanges,
      'formulas': kAngleFormulas,
      'inputs': kAngleInputs,
      'available_angles': angleResult.angles.keys.toList(growable: false),
      'unavailable_angles': kAngleOrder
          .where((code) => !angleResult.angles.containsKey(code))
          .toList(growable: false),
      'calibration': <String, dynamic>{
        'available': calibration.available,
        'warning': calibration.warning,
      },
    };
    final ragSummary = const DartRagAgent().summarize(summaryMap);

    return CephalometryResult(
      landmarks: landmarkPoints
          .map((point) => Offset(point.x, point.y))
          .toList(growable: false),
      measurements: measurements,
      findings: angleResult.warnings
          .map((warning) => warning.toString())
          .toList(growable: false),
      modelRevision: kModelRevision,
      calibrationWarning: calibration.warning,
      ragSummary: ragSummary,
      analysis: analysis,
      landmarkPoints: analysis.landmarks,
      angleMeasurements: analysis.angles,
      warnings: analysis.warnings,
      modelName: modelName,
      modelLicense: kModelLicense,
      calibration: calibration,
      mirroredForInference: mirrored,
    );
  }

  Future<OnnxCephalometrySession> _getSession() {
    final key = modelFilePath ?? modelAsset;
    return _sessions.putIfAbsent(key, () async {
      try {
        return await OnnxCephalometrySession.load(
          assetPath: modelAsset,
          filePath: modelFilePath,
        );
      } catch (error) {
        _sessions.remove(key);
        throw CephalometryException(
          'The ONNX model could not be loaded: $error',
        );
      }
    });
  }

  Future<_InferenceOutput> _infer(
    OnnxCephalometrySession session,
    DecodedImage image, {
    required bool mirror,
  }) async {
    final preprocessed = await Isolate.run(
      () => ImagePreprocessor.preprocess(
        image,
        mirror: mirror,
        // Matches transform/src/ceph_landmarks/inference.py: full image,
        // direct bilinear resize, then ImageNet normalization.
        cropForModel: false,
      ),
    );
    final heatmaps = await session.run(preprocessed.tensor);
    final points = LandmarkDecoder.decodeHeatmaps(
      heatmaps: heatmaps,
      originalWidth: image.width,
      originalHeight: image.height,
      inputWidth: preprocessed.width,
      inputHeight: preprocessed.height,
      cropLeft: preprocessed.cropLeft,
      cropTop: preprocessed.cropTop,
      scaleX: preprocessed.scaleX,
      scaleY: preprocessed.scaleY,
      mirrored: mirror,
    );
    return _InferenceOutput(points: points);
  }

  /// Releases the cached ONNX session(s).
  static Future<void> releaseModel() async {
    final pending = _sessions.values.toList(growable: false);
    _sessions.clear();
    for (final future in pending) {
      try {
        final session = await future;
        await session.dispose();
      } catch (_) {
        // The session failed to load; nothing to release.
      }
    }
  }
}

class _InferenceOutput {
  const _InferenceOutput({required this.points});

  final List<Point2> points;
}

class CephalometryException implements Exception {
  const CephalometryException(this.message);

  final String message;

  @override
  String toString() => message;
}
