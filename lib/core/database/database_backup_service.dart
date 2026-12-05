import 'dart:io';

import 'package:path/path.dart' as p;
import 'app_database.dart';
import 'db_exception.dart';

/// Creates a consistent backup snapshot of `odf_ai.db` and `patients/` images.
class DatabaseBackupService {
  DatabaseBackupService({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<String> backupToDirectory(String targetDirectoryPath) async {
    final dbPath = _appDatabase.databasePath;
    if (dbPath == null) {
      throw const AppDatabaseException('Database path is not available.');
    }

    try {
      await _appDatabase.database.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');

      final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
      final backupDir = Directory(p.join(targetDirectoryPath, 'odf_ai_backup_$stamp'));
      await backupDir.create(recursive: true);

      final dbFile = File(dbPath);
      if (await dbFile.exists()) {
        await dbFile.copy(p.join(backupDir.path, 'odf_ai.db'));
      }

      final patientsDir = Directory(p.join(_appDatabase.fileStore.rootPath, 'patients'));
      if (await patientsDir.exists()) {
        final targetPatients = Directory(p.join(backupDir.path, 'patients'));
        await _copyDirectory(patientsDir, targetPatients);
      }

      return backupDir.path;
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      final targetPath = p.join(destination.path, p.basename(entity.path));
      if (entity is Directory) {
        await _copyDirectory(entity, Directory(targetPath));
      } else if (entity is File) {
        await entity.copy(targetPath);
      }
    }
  }
}
