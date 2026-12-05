import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

String repoPath(String relative) {
  final root = Directory.current.path;
  return '$root${Platform.pathSeparator}'
      '${relative.replaceAll('/', Platform.pathSeparator)}';
}

Map<String, dynamic> loadManifest() {
  final file = File(repoPath('test/parity/fixtures/reference_manifest.json'));
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

String fnv1a32(Uint8List bytes) {
  var value = 0x811C9DC5;
  for (final byte in bytes) {
    value ^= byte;
    value = (value * 0x01000193) & 0xFFFFFFFF;
  }
  return value.toRadixString(16).padLeft(8, '0');
}

Uint8List float32Bytes(Float32List values) {
  return values.buffer.asUint8List(
    values.offsetInBytes,
    values.lengthInBytes,
  );
}

List<double> sampleValues(Float32List values, int count) {
  if (values.length <= count) {
    return values.map((value) => value.toDouble()).toList();
  }
  final result = <double>[];
  for (var i = 0; i < count; i++) {
    final index = (i * (values.length - 1) / (count - 1)).round();
    result.add(values[index]);
  }
  return result;
}
