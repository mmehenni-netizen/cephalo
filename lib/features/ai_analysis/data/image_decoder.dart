import 'dart:io';
import 'dart:ui' as ui;

import 'image_preprocessor.dart';
import 'png_decoder.dart';

/// Decodes an image file into straight-alpha RGBA bytes.
class ImageDecoder {
  ImageDecoder._();

  static Future<DecodedImage> decodeFile(String path) async {
    final bytes = await File(path).readAsBytes();
    if (bytes.isEmpty) {
      throw const FormatException('The selected image is empty.');
    }

    // PNG is lossless; decode it directly so alpha-bearing PNGs match Pillow
    // exactly instead of going through Skia's premultiplied-alpha pipeline.
    final png = PngRgbDecoder.tryDecode(bytes);
    if (png != null) return png;

    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      final image = frame.image;
      try {
        // `rawStraightRgba` keeps the original RGB values when alpha is
        // present, matching PIL's `convert("RGB")` behaviour of ignoring alpha.
        final byteData = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        if (byteData == null) {
          throw const FormatException('The image could not be decoded.');
        }
        final rgba = byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        );
        return DecodedImage(
          rgba: rgba,
          width: image.width,
          height: image.height,
        );
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
