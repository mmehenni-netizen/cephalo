import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'db_exception.dart';
import 'file_store.dart';
import 'migrations.dart';

/// Singleton manager for the local desktop SQLite database.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static bool _ffiInitialized = false;

  Database? _db;
  FileStore? _fileStore;
  String? _dbPath;

  Database get database {
    final db = _db;
    if (db == null || !db.isOpen) {
      throw const AppDatabaseException('Database is not initialized.');
    }
    return db;
  }

  FileStore get fileStore {
    final store = _fileStore;
    if (store == null) {
      throw const AppDatabaseException('File storage is not initialized.');
    }
    return store;
  }

  String? get databasePath => _dbPath;

  /// Must be called once on desktop before opening any SQLite connection.
  static void initDesktopFactory() {
    if (_ffiInitialized) return;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    _ffiInitialized = true;
  }

  /// Opens `<appSupportDir>/odf_ai/odf_ai.db`, runs migrations, and checks integrity.
  Future<void> open({String? customPath, FileStore? customFileStore}) async {
    if (_db != null && _db!.isOpen) return;

    initDesktopFactory();

    final store = customFileStore ?? await FileStore.defaultStore();
    _fileStore = store;

    final resolvedPath = customPath ?? p.join(store.rootPath, 'odf_ai.db');
    _dbPath = resolvedPath;

    if (resolvedPath != inMemoryDatabasePath) {
      final parent = Directory(p.dirname(resolvedPath));
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
    }

    final db = await openDatabase(
      resolvedPath,
      version: migrations.length,
      singleInstance: resolvedPath != inMemoryDatabasePath,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await db.rawQuery('PRAGMA journal_mode = WAL');
        await db.execute('PRAGMA synchronous = NORMAL');
        await db.rawQuery('PRAGMA busy_timeout = 5000');
      },
      onCreate: (db, version) async => _runMigrations(db, 1, version),
      onUpgrade: (db, oldVersion, newVersion) async =>
          _runMigrations(db, oldVersion + 1, newVersion),
    );

    final integrity = await db.rawQuery('PRAGMA integrity_check');
    final checkValue = integrity.isNotEmpty
        ? integrity.first.values.first?.toString().toLowerCase()
        : null;
    if (checkValue != 'ok') {
      await db.close();
      throw DatabaseCorruptedException(databasePath: resolvedPath);
    }

    _db = db;
  }

  static Future<void> _runMigrations(
    Database db,
    int fromVersion,
    int toVersion,
  ) async {
    for (var version = fromVersion; version <= toVersion; version++) {
      final statements = migrations[version - 1];
      await db.transaction((txn) async {
        for (final sql in statements) {
          await txn.execute(sql);
        }
      });
    }
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// Opens an isolated in-memory database instance for automated tests.
  static Future<AppDatabase> openForTesting({required FileStore fileStore}) async {
    final testDb = AppDatabase._();
    await testDb.open(
      customPath: inMemoryDatabasePath,
      customFileStore: fileStore,
    );
    return testDb;
  }
}
