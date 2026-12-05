import 'image_selection.dart';

/// Web fallback. On-device analysis is unavailable in the browser build.
Future<ImagePickResult> pickImage() async => const ImagePickResult.error(
      'File selection is not supported on this platform.',
    );
