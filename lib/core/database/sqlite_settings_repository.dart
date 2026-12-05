import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app_database.dart';
import 'db_exception.dart';
import 'settings_repository.dart';
import 'time_utils.dart';

class SqliteSettingsRepository implements SettingsRepository {
  SqliteSettingsRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  @override
  Future<String?> get(String key) async {
    try {
      final rows = await _appDatabase.database.query(
        'app_setting',
        columns: const ['value'],
        where: 'key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return rows.first['value'] as String?;
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> set(String key, String value) async {
    try {
      await _appDatabase.database.insert(
        'app_setting',
        {
          'key': key,
          'value': value,
          'updated_at': TimeUtils.nowUtcIso(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }
}
