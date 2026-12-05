import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// User-safe exception thrown by the local SQLite database and repositories.
class AppDatabaseException implements Exception {
  const AppDatabaseException(this.message, {this.isIntegrityError = false});

  final String message;
  final bool isIntegrityError;

  @override
  String toString() => message;
}

/// Thrown during startup if `PRAGMA integrity_check` fails.
class DatabaseCorruptedException extends AppDatabaseException {
  const DatabaseCorruptedException({required this.databasePath})
      : super('The database appears damaged', isIntegrityError: true);

  final String databasePath;
}

/// Maps low-level SQLite / platform errors to safe, plain-language messages.
AppDatabaseException mapDatabaseException(Object error) {
  if (error is AppDatabaseException) return error;

  if (error is DatabaseException) {
    final msg = error.toString().toLowerCase();
    if (error.isUniqueConstraintError()) {
      return const AppDatabaseException(
        'A duplicate record already exists.',
      );
    }
    if (error.isNotNullConstraintError() ||
        msg.contains('check constraint') ||
        msg.contains('foreign key constraint')) {
      return const AppDatabaseException(
        'The submitted record contains invalid or missing required fields.',
      );
    }
    if (msg.contains('database is locked') || msg.contains('busy')) {
      return const AppDatabaseException(
        'The database is busy. Please try again in a moment.',
      );
    }
    if (error.isReadOnlyError() || msg.contains('readonly')) {
      return const AppDatabaseException(
        'The database is read-only and cannot save changes.',
      );
    }
    if (msg.contains('full') || msg.contains('no space')) {
      return const AppDatabaseException(
        'Disk storage is full. Free some space and try again.',
      );
    }
  }

  return const AppDatabaseException(
    'A local database error occurred. Please try again.',
  );
}
