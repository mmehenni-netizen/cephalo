import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:odf_ai/core/constants/app_constants.dart';

import 'image_selection_stub.dart'
    if (dart.library.io) 'image_selection_io.dart' as platform;

/// Validated image chosen by the clinician.
class PickedImage {
  const PickedImage({
    required this.provider,
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.widthPx,
    required this.heightPx,
    this.isDemo = false,
  });

  final ImageProvider provider;
  final String name;
  final String path;
  final int sizeBytes;
  final int widthPx;
  final int heightPx;
  final bool isDemo;
}

class ImagePickResult {
  const ImagePickResult.success(this.image)
      : errorMessage = null,
        cancelled = false;

  const ImagePickResult.error(this.errorMessage)
      : image = null,
        cancelled = false;

  const ImagePickResult.cancelled()
      : image = null,
        errorMessage = null,
        cancelled = true;

  final PickedImage? image;
  final String? errorMessage;
  final bool cancelled;
}

/// Validates extension, size, and decodes image dimensions from bytes.
Future<ImagePickResult> validateImageBytes({
  required Uint8List bytes,
  required String name,
  required String path,
  bool isDemo = false,
}) async {
  final dot = name.lastIndexOf('.');
  final ext = dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  if (!isDemo && !AppConstants.acceptedImageFormats.contains(ext)) {
    return const ImagePickResult.error(
      'Unsupported file format. Please choose a JPG or PNG radiograph.',
    );
  }
  if (bytes.isEmpty) {
    return const ImagePickResult.error(
      'The selected file is empty or unreadable. Please choose another file.',
    );
  }
  if (bytes.length > AppConstants.maxImageSizeBytes) {
    return const ImagePickResult.error(
      'This file exceeds the ${AppConstants.maxImageSizeLabel} limit. Choose a smaller JPG or PNG image.',
    );
  }

  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final width = frame.image.width;
    final height = frame.image.height;
    frame.image.dispose();
    codec.dispose();
    if (width <= 0 || height <= 0) {
      return const ImagePickResult.error(
        'This image has invalid dimensions. Please choose another file.',
      );
    }
    return ImagePickResult.success(
      PickedImage(
        provider: MemoryImage(bytes),
        name: name,
        path: path,
        sizeBytes: bytes.length,
        widthPx: width,
        heightPx: height,
        isDemo: isDemo,
      ),
    );
  } catch (_) {
    return const ImagePickResult.error(
      'This image could not be decoded. Choose a valid, uncorrupted JPG or PNG file.',
    );
  }
}

/// Opens the platform file picker and returns a validated image or friendly error.
Future<ImagePickResult> pickImage() => platform.pickImage();
