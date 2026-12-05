import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'analysis_config.dart';

/// Loads the cephalometry ONNX model once and runs inference.
class OnnxCephalometrySession {
  OnnxCephalometrySession._({
    required OrtSession session,
    required this.inputName,
    required this.outputName,
    required this.modelPath,
  }) : _session = session;

  final OrtSession _session;
  final String inputName;
  final String outputName;
  final String? modelPath;

  static Future<OnnxCephalometrySession> load({
    String? assetPath,
    String? filePath,
  }) async {
    final runtime = OnnxRuntime();
    final options = OrtSessionOptions(
      providers: const <OrtProvider>[OrtProvider.CPU],
      intraOpNumThreads: 4,
      interOpNumThreads: 1,
      useArena: true,
    );

    final OrtSession session;
    if (filePath != null) {
      final file = File(filePath);
      if (!await file.exists()) {
        throw FileSystemException(
          'The ONNX model file is missing.',
          filePath,
        );
      }
      session = await runtime.createSession(filePath, options: options);
    } else {
      session = await runtime.createSessionFromAsset(
        assetPath ?? kDefaultModelAsset,
        options: options,
      );
    }

    if (session.inputNames.isEmpty || session.outputNames.isEmpty) {
      await session.close();
      throw const FormatException('The ONNX model has no input or output.');
    }

    return OnnxCephalometrySession._(
      session: session,
      inputName: session.inputNames.first,
      outputName: session.outputNames.first,
      modelPath: filePath,
    );
  }

  /// Runs one `[1, 3, 768, 768]` float32 input and returns the flattened
  /// `[1, 29, 192, 192]` heatmap tensor.
  Future<Float32List> run(Float32List input) async {
    final expected = 3 * kInputSize * kInputSize;
    if (input.length != expected) {
      throw ArgumentError(
        'Unexpected input tensor length ${input.length}; expected $expected.',
      );
    }

    OrtValue? tensor;
    final outputs = <String, OrtValue>{};
    try {
      tensor = await OrtValue.fromList(
        input,
        <int>[1, 3, kInputSize, kInputSize],
      );
      outputs.addAll(await _session.run(<String, OrtValue>{inputName: tensor}));
      final output = outputs[outputName];
      if (output == null) {
        throw StateError('The model did not return "$outputName".');
      }
      final flat = await output.asFlattenedList();
      final result = Float32List(flat.length);
      for (var i = 0; i < flat.length; i++) {
        final value = flat[i];
        if (value is! num) {
          throw StateError('The model returned a non-numeric heatmap value.');
        }
        result[i] = value.toDouble();
      }
      return result;
    } finally {
      if (tensor != null) {
        await tensor.dispose();
      }
      for (final output in outputs.values) {
        await output.dispose();
      }
    }
  }

  Future<void> dispose() => _session.close();
}
