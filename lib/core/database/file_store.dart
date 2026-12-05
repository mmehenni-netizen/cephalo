import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'db_exception.dart';

/// Stores and resolves radiograph files relative to `<appSupportDir>/odf_ai/`.
class FileStore {
  FileStore({required Directory rootDirectory}) : _root = rootDirectory;

  static const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png'};

  final Directory _root;

  String get rootPath => _root.path;

  static Future<FileStore> defaultStore() async {
    final supportDir = await getApplicationSupportDirectory();
    final root = Directory(p.join(supportDir.path, 'odf_ai'));
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return FileStore(rootDirectory: root);
  }

  String _sanitizeExtension(String sourcePath) {
    final rawExt = p.extension(sourcePath).replaceFirst('.', '').toLowerCase();
    if (!_allowedExtensions.contains(rawExt)) {
      throw const AppDatabaseException(
        'Unsupported image format. Only JPG and PNG files can be stored.',
      );
    }
    return rawExt;
  }

  /// Copies [sourcePath] atomically into `patients/<patientId>/<sessionId>/original.<ext>`
  /// and returns the relative POSIX path stored in SQLite.
  Future<String> copySessionImage({
    required String patientId,
    required String sessionId,
    required String sourcePath,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const AppDatabaseException('The selected image file could not be read.');
    }

    final ext = _sanitizeExtension(sourcePath);
    final relativePath = 'patients/$patientId/$sessionId/original.$ext';
    final targetPath = resolveAbsolutePath(relativePath);
    final targetDir = Directory(p.dirname(targetPath));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final tempPath = '$targetPath.tmp';
    final tempFile = File(tempPath);
    try {
      await sourceFile.copy(tempPath);
      await tempFile.rename(targetPath);
      return relativePath;
    } catch (_) {
      if (await tempFile.exists()) {
        await tempFile.delete().catchError((_) => tempFile);
      }
      throw const AppDatabaseException('Could not save the image file to local storage.');
    }
  }

  /// Resolves a database-stored relative path safely under [rootPath].
  String resolveAbsolutePath(String relativePath) {
    final normalized = relativePath.replaceAll('\\', '/');
    final segments = normalized.split('/').where((s) => s.isNotEmpty && s != '..' && s != '.');
    return p.joinAll([_root.path, ...segments]);
  }

  /// Returns an existing [File] for [relativePath], or `null` if missing.
  File? resolveExistingFile(String? relativePath) {
    if (relativePath == null || relativePath.trim().isEmpty) return null;
    final file = File(resolveAbsolutePath(relativePath));
    return file.existsSync() ? file : null;
  }

  Future<void> deleteRelativeFile(String? relativePath) async {
    if (relativePath == null || relativePath.trim().isEmpty) return;
    final file = File(resolveAbsolutePath(relativePath));
    if (await file.exists()) {
      await file.delete().catchError((_) => file);
    }
  }

  Future<void> deleteSessionFolder({
    required String patientId,
    required String sessionId,
  }) async {
    final dir = Directory(p.join(_root.path, 'patients', patientId, sessionId));
    if (await dir.exists()) {
      await dir.delete(recursive: true).catchError((_) => dir);
    }
  }

  Future<void> deletePatientFolder(String patientId) async {
    final dir = Directory(p.join(_root.path, 'patients', patientId));
    if (await dir.exists()) {
      await dir.delete(recursive: true).catchError((_) => dir);
    }
  }
}
