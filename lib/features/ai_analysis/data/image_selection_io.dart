import 'dart:io';

import 'image_selection.dart';

/// Opens the native file picker on desktop platforms without adding a package.
Future<ImagePickResult> pickImage() async {
  // Widget tests cannot interact with a native dialog.
  if (Platform.environment['FLUTTER_TEST'] == 'true') {
    return const ImagePickResult.error(
      'The native file picker is unavailable in widget tests.',
    );
  }

  if (Platform.isWindows) return _pickWindows();
  if (Platform.isMacOS) return _pickMacOs();
  if (Platform.isLinux) return _pickLinux();
  return const ImagePickResult.error('File selection is not supported on this platform.');
}

Future<ImagePickResult> _pickWindows() async {
  const script = r'''
Add-Type -AssemblyName System.Windows.Forms
$dialog = New-Object System.Windows.Forms.OpenFileDialog
$dialog.Title = 'Choose radiograph'
$dialog.Filter = 'Images (*.jpg;*.jpeg;*.png)|*.jpg;*.jpeg;*.png|All files (*.*)|*.*'
$dialog.CheckFileExists = $true
if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  [Console]::Out.Write($dialog.FileName)
}
''';

  try {
    final result = await Process.run(
      'powershell.exe',
      const ['-NoProfile', '-STA', '-Command', script],
    );
    if (result.exitCode != 0) return const ImagePickResult.cancelled();
    return _fromPath(result.stdout.toString().trim());
  } on ProcessException {
    return const ImagePickResult.error('Could not open the Windows file picker.');
  }
}

Future<ImagePickResult> _pickMacOs() async {
  const script = 'POSIX path of (choose file with prompt "Choose radiograph")';

  try {
    final result = await Process.run('osascript', const ['-e', script]);
    if (result.exitCode != 0) return const ImagePickResult.cancelled();
    return _fromPath(result.stdout.toString().trim());
  } on ProcessException {
    return const ImagePickResult.error('Could not open the macOS file picker.');
  }
}

Future<ImagePickResult> _pickLinux() async {
  try {
    final result = await Process.run('zenity', const [
      '--file-selection',
      '--title=Choose radiograph',
      '--file-filter=Images | *.png *.jpg *.jpeg',
      '--file-filter=All files | *',
    ]);
    if (result.exitCode != 0) return const ImagePickResult.cancelled();
    return _fromPath(result.stdout.toString().trim());
  } on ProcessException {
    return const ImagePickResult.error('Could not open the Linux file picker.');
  }
}

Future<ImagePickResult> _fromPath(String path) async {
  if (path.isEmpty) return const ImagePickResult.cancelled();

  final file = File(path);
  try {
    if (!await file.exists()) {
      return const ImagePickResult.error('The selected file does not exist.');
    }
    final name = path.split(Platform.pathSeparator).last;
    final bytes = await file.readAsBytes();
    return validateImageBytes(bytes: bytes, name: name, path: path);
  } catch (_) {
    return const ImagePickResult.error(
      'Could not read the selected file. Check permissions or choose another file.',
    );
  }
}
