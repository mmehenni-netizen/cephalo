import 'dart:math' as math;
import 'dart:typed_data';

import 'analysis_config.dart';

class DecodedImage {
  const DecodedImage({
    required this.rgba,
    required this.width,
    required this.height,
  });

  /// Raw RGBA bytes in row-major order, straight (non-premultiplied) alpha.
  final Uint8List rgba;
  final int width;
  final int height;
}

class PreprocessedImage {
  const PreprocessedImage({
    required this.tensor,
    required this.resizedRgb,
    required this.width,
    required this.height,
    this.cropLeft = 0,
    this.cropTop = 0,
    this.scaleX = 1,
    this.scaleY = 1,
  });

  /// NCHW float32 tensor, shape `[1, 3, 768, 768]`.
  final Float32List tensor;

  /// RGB bytes after the Pillow-compatible resize, useful for parity tests.
  final Uint8List resizedRgb;

  final int width;
  final int height;
  final int cropLeft;
  final int cropTop;
  final double scaleX;
  final double scaleY;
}

/// Reproduces the Python preprocessing exactly.
///
/// The transform-model contract uses the full source image and a direct
/// bilinear resize to the model input. Set [cropForModel] only for an explicit
/// crop experiment; production inference leaves it disabled. The resize is a
/// Dart port of Pillow 13's `ImagingResample` BILINEAR path,
/// including its integer coefficient quantisation and pass ordering. A plain
/// two-tap bilinear resize is not sufficient for tensor parity.
class ImagePreprocessor {
  ImagePreprocessor._();

  /// ImageNet constants rounded to float32 exactly like numpy's float32 array.
  static final Float32List _mean = Float32List.fromList(kImageNetMean);
  static final Float32List _std = Float32List.fromList(kImageNetStd);

  static PreprocessedImage preprocess(
    DecodedImage image, {
    bool mirror = false,
    int targetSize = kInputSize,
    bool cropForModel = false,
  }) {
    final full = _toRgb(image, mirror: mirror);
    var source = full;
    var sourceWidth = image.width;
    var sourceHeight = image.height;
    var cropLeft = 0;
    var cropTop = 0;
    var scaleX = 1.0;
    var scaleY = 1.0;
    if (cropForModel) {
      final scale = math.max(
        targetSize / image.width,
        targetSize / image.height,
      );
      sourceWidth = math.max(targetSize, (image.width * scale).ceil());
      sourceHeight = math.max(targetSize, (image.height * scale).ceil());
      scaleX = sourceWidth / image.width;
      scaleY = sourceHeight / image.height;
      source = _resizePilBilinear(
        full,
        image.width,
        image.height,
        sourceWidth,
        sourceHeight,
      );
      cropLeft = (sourceWidth - targetSize) ~/ 2;
      cropTop = (sourceHeight - targetSize) ~/ 2;
      source = _crop(
        source,
        sourceWidth,
        sourceHeight,
        cropLeft,
        cropTop,
        targetSize,
      );
      sourceWidth = targetSize;
      sourceHeight = targetSize;
    }
    final resized = _resizePilBilinear(
      source,
      sourceWidth,
      sourceHeight,
      targetSize,
      targetSize,
    );
    final tensor = _normalise(resized, targetSize);
    return PreprocessedImage(
      tensor: tensor,
      resizedRgb: resized,
      width: targetSize,
      height: targetSize,
      cropLeft: cropLeft,
      cropTop: cropTop,
      scaleX: scaleX,
      scaleY: scaleY,
    );
  }

  static Uint8List _crop(
    Uint8List source,
    int sourceWidth,
    int sourceHeight,
    int left,
    int top,
    int size,
  ) {
    final output = Uint8List(size * size * 3);
    for (var y = 0; y < size; y++) {
      final sourceOffset = ((top + y) * sourceWidth + left) * 3;
      final targetOffset = y * size * 3;
      output.setRange(
        targetOffset,
        targetOffset + size * 3,
        source,
        sourceOffset,
      );
    }
    return output;
  }

  static Uint8List _toRgb(DecodedImage image, {required bool mirror}) {
    final width = image.width;
    final height = image.height;
    if (width <= 0 || height <= 0) {
      throw const FormatException('The image has invalid dimensions.');
    }
    if (image.rgba.length < width * height * 4) {
      throw const FormatException('The image buffer is incomplete.');
    }
    final out = Uint8List(width * height * 3);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      for (var x = 0; x < width; x++) {
        final sourceX = mirror ? width - 1 - x : x;
        final sourceIndex = (row + sourceX) * 4;
        final targetIndex = (row + x) * 3;
        // PIL's `convert("RGB")` from RGBA drops alpha; it never composites.
        out[targetIndex] = image.rgba[sourceIndex];
        out[targetIndex + 1] = image.rgba[sourceIndex + 1];
        out[targetIndex + 2] = image.rgba[sourceIndex + 2];
      }
    }
    return out;
  }

  static Float32List _normalise(Uint8List rgb, int size) {
    final plane = size * size;
    final tensor = Float32List(3 * plane);
    final scratch = Float32List(1);

    double f32(double value) {
      scratch[0] = value;
      return scratch[0];
    }

    for (var y = 0; y < size; y++) {
      final row = y * size;
      for (var x = 0; x < size; x++) {
        final pixel = (row + x) * 3;
        final index = row + x;
        for (var channel = 0; channel < 3; channel++) {
          final divided = f32(rgb[pixel + channel] / 255.0);
          final centred = f32(divided - _mean[channel]);
          tensor[channel * plane + index] = f32(centred / _std[channel]);
        }
      }
    }
    return tensor;
  }

  static Uint8List _resizePilBilinear(
    Uint8List source,
    int sourceWidth,
    int sourceHeight,
    int targetWidth,
    int targetHeight,
  ) {
    final needHorizontal = targetWidth != sourceWidth;
    final needVertical = targetHeight != sourceHeight;
    if (!needHorizontal && !needVertical) {
      return Uint8List.fromList(source);
    }

    // Pillow's ImagingResampleInner pass ordering.
    final horizontalFirst =
        !((sourceHeight - targetHeight) > 0 &&
            (sourceHeight - targetHeight) > (sourceWidth - targetWidth) * 2);

    if (needHorizontal && needVertical) {
      if (horizontalFirst) {
        final horizontal = _resampleHorizontal(
          source,
          sourceWidth,
          sourceHeight,
          targetWidth,
          _precomputeCoeffs(sourceWidth, targetWidth),
        );
        return _resampleVertical(
          horizontal,
          targetWidth,
          sourceHeight,
          targetHeight,
          _precomputeCoeffs(sourceHeight, targetHeight),
        );
      }
      final vertical = _resampleVertical(
        source,
        sourceWidth,
        sourceHeight,
        targetHeight,
        _precomputeCoeffs(sourceHeight, targetHeight),
      );
      return _resampleHorizontal(
        vertical,
        sourceWidth,
        targetHeight,
        targetWidth,
        _precomputeCoeffs(sourceWidth, targetWidth),
      );
    }

    if (needHorizontal) {
      return _resampleHorizontal(
        source,
        sourceWidth,
        sourceHeight,
        targetWidth,
        _precomputeCoeffs(sourceWidth, targetWidth),
      );
    }
    return _resampleVertical(
      source,
      sourceWidth,
      sourceHeight,
      targetHeight,
      _precomputeCoeffs(sourceHeight, targetHeight),
    );
  }

  static _ResampleCoeffs _precomputeCoeffs(int inputSize, int outputSize) {
    final scale = inputSize / outputSize;
    final filterScale = math.max(1.0, scale);
    final support = filterScale;
    final kernelSize = support.ceil() * 2 + 1;

    final bounds = Int32List(outputSize * 2);
    final kernel = Int32List(outputSize * kernelSize);
    final invFilterScale = 1.0 / filterScale;

    for (var outputIndex = 0; outputIndex < outputSize; outputIndex++) {
      final center = (outputIndex + 0.5) * scale;
      var minimum = (center - support + 0.5).truncate();
      if (minimum < 0) minimum = 0;
      var maximum = (center + support + 0.5).truncate();
      if (maximum > inputSize) maximum = inputSize;
      maximum -= minimum;

      final weights = Float64List(math.max(maximum, 0));
      var sum = 0.0;
      for (var i = 0; i < maximum; i++) {
        final position = (i + minimum - center + 0.5) * invFilterScale;
        final weight = position.abs() < 1.0 ? 1.0 - position.abs() : 0.0;
        weights[i] = weight;
        sum += weight;
      }
      if (sum != 0.0) {
        for (var i = 0; i < maximum; i++) {
          weights[i] /= sum;
        }
      }

      final offset = outputIndex * kernelSize;
      for (var i = 0; i < maximum; i++) {
        final value = weights[i] * 4194304.0; // 1 << 22
        kernel[offset + i] = value < 0
            ? (-0.5 + value).truncate()
            : (0.5 + value).truncate();
      }
      bounds[outputIndex * 2] = minimum;
      bounds[outputIndex * 2 + 1] = maximum;
    }

    return _ResampleCoeffs(
      kernelSize: kernelSize,
      bounds: bounds,
      kernel: kernel,
    );
  }

  static Uint8List _resampleHorizontal(
    Uint8List source,
    int sourceWidth,
    int sourceHeight,
    int targetWidth,
    _ResampleCoeffs coeffs,
  ) {
    final output = Uint8List(targetWidth * sourceHeight * 3);
    for (var y = 0; y < sourceHeight; y++) {
      final sourceRow = y * sourceWidth;
      final outputRow = y * targetWidth;
      for (var x = 0; x < targetWidth; x++) {
        final minimum = coeffs.bounds[x * 2];
        final count = coeffs.bounds[x * 2 + 1];
        final kernelOffset = x * coeffs.kernelSize;
        final outputIndex = (outputRow + x) * 3;
        for (var channel = 0; channel < 3; channel++) {
          var sum = 1 << 21;
          for (var i = 0; i < count; i++) {
            final pixel = (sourceRow + minimum + i) * 3 + channel;
            sum += source[pixel] * coeffs.kernel[kernelOffset + i];
          }
          output[outputIndex + channel] = _clip8(sum);
        }
      }
    }
    return output;
  }

  static Uint8List _resampleVertical(
    Uint8List source,
    int sourceWidth,
    int sourceHeight,
    int targetHeight,
    _ResampleCoeffs coeffs,
  ) {
    final output = Uint8List(sourceWidth * targetHeight * 3);
    for (var y = 0; y < targetHeight; y++) {
      final minimum = coeffs.bounds[y * 2];
      final count = coeffs.bounds[y * 2 + 1];
      final kernelOffset = y * coeffs.kernelSize;
      final outputRow = y * sourceWidth;
      for (var x = 0; x < sourceWidth; x++) {
        final outputIndex = (outputRow + x) * 3;
        for (var channel = 0; channel < 3; channel++) {
          var sum = 1 << 21;
          for (var i = 0; i < count; i++) {
            final pixel = ((minimum + i) * sourceWidth + x) * 3 + channel;
            sum += source[pixel] * coeffs.kernel[kernelOffset + i];
          }
          output[outputIndex + channel] = _clip8(sum);
        }
      }
    }
    return output;
  }

  static int _clip8(int value) {
    final shifted = value >> 22;
    if (shifted < 0) return 0;
    if (shifted > 255) return 255;
    return shifted;
  }
}

class _ResampleCoeffs {
  const _ResampleCoeffs({
    required this.kernelSize,
    required this.bounds,
    required this.kernel,
  });

  final int kernelSize;
  final Int32List bounds;
  final Int32List kernel;
}
