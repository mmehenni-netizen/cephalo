import 'dart:io';
import 'dart:typed_data';

import 'image_preprocessor.dart';

/// Minimal lossless PNG decoder used to recover the exact RGB samples that
/// Pillow's `Image.convert("RGB")` produces.
///
/// Flutter's image codec stores RGBA images with premultiplied alpha, so
/// unpremultiplying can change a channel by one. Pillow ignores alpha instead
/// of compositing, so a direct PNG decode is the only way to reproduce its
/// pixels exactly.
///
/// Supported: 8-bit grayscale, grayscale+alpha, RGB, RGBA, and palette PNGs
/// without interlacing. Anything else returns `null` and the caller falls back
/// to Flutter's codec.
class PngRgbDecoder {
  PngRgbDecoder._();

  static const List<int> _signature = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  ];

  static bool isPng(Uint8List bytes) {
    if (bytes.length < _signature.length) return false;
    for (var i = 0; i < _signature.length; i++) {
      if (bytes[i] != _signature[i]) return false;
    }
    return true;
  }

  /// Returns the decoded image, or `null` when the PNG variant is unsupported.
  static DecodedImage? tryDecode(Uint8List bytes) {
    if (!isPng(bytes)) return null;

    var offset = 8;
    int? width;
    int? height;
    int? bitDepth;
    int? colorType;
    int? interlace;
    var palette = const <int>[];
    final idat = BytesBuilder(copy: false);

    while (offset + 8 <= bytes.length) {
      final length = _readUint32(bytes, offset);
      final type = String.fromCharCodes(bytes, offset + 4, offset + 8);
      final dataStart = offset + 8;
      final dataEnd = dataStart + length;
      if (dataEnd + 4 > bytes.length) return null;
      switch (type) {
        case 'IHDR':
          if (length < 13) return null;
          width = _readUint32(bytes, dataStart);
          height = _readUint32(bytes, dataStart + 4);
          bitDepth = bytes[dataStart + 8];
          colorType = bytes[dataStart + 9];
          interlace = bytes[dataStart + 12];
        case 'PLTE':
          palette = bytes.sublist(dataStart, dataEnd);
        case 'IDAT':
          idat.add(Uint8List.sublistView(bytes, dataStart, dataEnd));
        case 'IEND':
          offset = bytes.length;
          continue;
        default:
          break;
      }
      offset = dataEnd + 4;
      if (type == 'IEND') break;
    }

    if (width == null ||
        height == null ||
        bitDepth != 8 ||
        interlace != 0 ||
        width <= 0 ||
        height <= 0) {
      return null;
    }

    final channels = switch (colorType) {
      0 => 1,
      2 => 3,
      3 => 1,
      4 => 2,
      6 => 4,
      _ => -1,
    };
    if (channels < 0) return null;
    if (colorType == 3 && palette.length < 3) return null;

    final raw = Uint8List.fromList(ZLibDecoder().convert(idat.takeBytes()));
    final rowBytes = width * channels;
    final expected = height * (rowBytes + 1);
    if (raw.length < expected) return null;

    final rgba = Uint8List(width * height * 4);
    var previous = Uint8List(rowBytes);
    var current = Uint8List(rowBytes);
    var source = 0;

    for (var y = 0; y < height; y++) {
      final filter = raw[source++];
      for (var x = 0; x < rowBytes; x++) {
        final value = raw[source++];
        final left = x >= channels ? current[x - channels] : 0;
        final up = previous[x];
        final upLeft = x >= channels ? previous[x - channels] : 0;
        current[x] = switch (filter) {
          0 => value,
          1 => value + left,
          2 => value + up,
          3 => value + ((left + up) >> 1),
          4 => value + _paeth(left, up, upLeft),
          _ => value,
        } & 0xFF;
      }

      var target = y * width * 4;
      for (var x = 0; x < width; x++) {
        final base = x * channels;
        int r;
        int g;
        int b;
        switch (colorType) {
          case 0:
            r = g = b = current[base];
          case 2:
            r = current[base];
            g = current[base + 1];
            b = current[base + 2];
          case 3:
            final index = current[base] * 3;
            if (index + 2 >= palette.length) return null;
            r = palette[index];
            g = palette[index + 1];
            b = palette[index + 2];
          case 4:
            r = g = b = current[base];
          case 6:
            r = current[base];
            g = current[base + 1];
            b = current[base + 2];
          default:
            return null;
        }
        rgba[target] = r;
        rgba[target + 1] = g;
        rgba[target + 2] = b;
        rgba[target + 3] = 255;
        target += 4;
      }

      final swap = previous;
      previous = current;
      current = swap;
    }

    return DecodedImage(rgba: rgba, width: width, height: height);
  }

  static int _readUint32(Uint8List bytes, int offset) {
    return (bytes[offset] << 24) |
        (bytes[offset + 1] << 16) |
        (bytes[offset + 2] << 8) |
        bytes[offset + 3];
  }

  static int _paeth(int left, int up, int upLeft) {
    final estimate = left + up - upLeft;
    final distanceLeft = (estimate - left).abs();
    final distanceUp = (estimate - up).abs();
    final distanceUpLeft = (estimate - upLeft).abs();
    if (distanceLeft <= distanceUp && distanceLeft <= distanceUpLeft) {
      return left;
    }
    if (distanceUp <= distanceUpLeft) return up;
    return upLeft;
  }
}
