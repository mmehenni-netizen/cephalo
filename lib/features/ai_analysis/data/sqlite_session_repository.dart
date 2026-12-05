import 'package:odf_ai/core/database/app_database.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/database/id_generator.dart';
import 'package:odf_ai/core/database/time_utils.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import 'package:odf_ai/features/reports/data/report.dart';
import 'session_repository.dart';

class SqliteSessionRepository implements SessionRepository {
  SqliteSessionRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  static const Set<String> _validLandmarkSources = {
    'none',
    'ai',
    'manual',
    'ai_corrected',
  };

  @override
  Future<PatientSession> createDraft({
    required String patientId,
    required String sourceImagePath,
    required int widthPx,
    required int heightPx,
  }) async {
    if (widthPx <= 0 || heightPx <= 0) {
      throw const AppDatabaseException('Image dimensions must be positive.');
    }

    final db = _appDatabase.database;
    final store = _appDatabase.fileStore;
    final sessionId = generateUuidV4();
    final nowIso = TimeUtils.nowUtcIso();
    final nowDt = DateTime.parse(nowIso);
    final today = TimeUtils.todayYmd();

    final relativePath = await store.copySessionImage(
      patientId: patientId,
      sessionId: sessionId,
      sourcePath: sourceImagePath,
    );

    final session = PatientSession(
      id: sessionId,
      patientId: patientId,
      sessionDate: today,
      status: SessionStatus.draft,
      originalImagePath: relativePath,
      widthPx: widthPx,
      heightPx: heightPx,
      landmarksSource: LandmarksSource.none,
      landmarks: const {},
      createdAt: nowDt,
      updatedAt: nowDt,
    );

    try {
      await db.transaction((txn) async {
        await txn.insert('session', session.toMap());
      });
      return session;
    } catch (error) {
      await store.deleteSessionFolder(patientId: patientId, sessionId: sessionId);
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<PatientSession?> getById(String id) async {
    try {
      final db = _appDatabase.database;
      final rows = await db.query(
        'session',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return null;

      final measurementRows = await db.query(
        'measurement',
        where: 'session_id = ?',
        whereArgs: [id],
        orderBy: 'id ASC',
      );
      final findingRows = await db.query(
        'finding',
        where: 'session_id = ?',
        whereArgs: [id],
        orderBy: 'position ASC',
      );

      return PatientSession.fromMap(
        rows.first,
        measurements: measurementRows.map(MeasurementRecord.fromMap).toList(),
        findings: findingRows.map((r) => r['text'] as String).toList(),
      );
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<List<PatientSession>> listForPatient(String patientId) async {
    try {
      final rows = await _appDatabase.database.query(
        'session',
        where: 'patient_id = ?',
        whereArgs: [patientId],
        orderBy: 'session_date DESC, created_at DESC',
      );
      return rows.map(PatientSession.fromMap).toList();
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> saveLandmarks({
    required String sessionId,
    required Map<String, Offset01> landmarks,
    required String source,
  }) async {
    if (!_validLandmarkSources.contains(source)) {
      throw const AppDatabaseException('Invalid landmark source.');
    }

    try {
      final count = await _appDatabase.database.update(
        'session',
        {
          'landmarks': PatientSession.encodeLandmarks(landmarks),
          'landmarks_source': source,
          'updated_at': TimeUtils.nowUtcIso(),
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );
      if (count == 0) {
        throw const AppDatabaseException('Session record was not found.');
      }
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> setCalibration({
    required String sessionId,
    double? mmPerPixel,
  }) async {
    if (mmPerPixel != null && mmPerPixel <= 0) {
      throw const AppDatabaseException('Calibration must be greater than 0.');
    }

    try {
      final count = await _appDatabase.database.update(
        'session',
        {
          'mm_per_pixel': mmPerPixel,
          'updated_at': TimeUtils.nowUtcIso(),
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );
      if (count == 0) {
        throw const AppDatabaseException('Session record was not found.');
      }
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> replaceMeasurements(
    String sessionId,
    List<MeasurementRecord> items,
  ) async {
    try {
      final db = _appDatabase.database;
      await db.transaction((txn) async {
        await txn.delete(
          'measurement',
          where: 'session_id = ?',
          whereArgs: [sessionId],
        );
        for (final item in items) {
          await txn.insert('measurement', {
            'session_id': sessionId,
            'code': item.code,
            'label': item.label,
            'value': item.value,
            'unit': item.unit,
          });
        }
        await txn.update(
          'session',
          {'updated_at': TimeUtils.nowUtcIso()},
          where: 'id = ?',
          whereArgs: [sessionId],
        );
      });
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> replaceFindings(String sessionId, List<String> findings) async {
    try {
      final db = _appDatabase.database;
      final cleaned = findings.map((f) => f.trim()).where((f) => f.isNotEmpty).toList();
      await db.transaction((txn) async {
        await txn.delete(
          'finding',
          where: 'session_id = ?',
          whereArgs: [sessionId],
        );
        for (var i = 0; i < cleaned.length; i++) {
          await txn.insert('finding', {
            'session_id': sessionId,
            'position': i,
            'text': cleaned[i],
          });
        }
        await txn.update(
          'session',
          {'updated_at': TimeUtils.nowUtcIso()},
          where: 'id = ?',
          whereArgs: [sessionId],
        );
      });
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> replaceImage({
    required String sessionId,
    required String newSourceImagePath,
    required int widthPx,
    required int heightPx,
  }) async {
    if (widthPx <= 0 || heightPx <= 0) {
      throw const AppDatabaseException('Image dimensions must be positive.');
    }

    final db = _appDatabase.database;
    final store = _appDatabase.fileStore;

    final existingRows = await db.query(
      'session',
      columns: const ['patient_id', 'original_image_path'],
      where: 'id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    if (existingRows.isEmpty) {
      throw const AppDatabaseException('Session record was not found.');
    }

    final patientId = existingRows.first['patient_id'] as String;
    final oldRelativePath = existingRows.first['original_image_path'] as String;

    final newRelativePath = await store.copySessionImage(
      patientId: patientId,
      sessionId: sessionId,
      sourcePath: newSourceImagePath,
    );

    try {
      await db.transaction((txn) async {
        await txn.update(
          'session',
          {
            'original_image_path': newRelativePath,
            'cropped_image_path': null,
            'annotated_image_path': null,
            'width_px': widthPx,
            'height_px': heightPx,
            'landmarks': '{}',
            'landmarks_source': 'none',
            'updated_at': TimeUtils.nowUtcIso(),
          },
          where: 'id = ?',
          whereArgs: [sessionId],
        );
        await txn.delete(
          'measurement',
          where: 'session_id = ?',
          whereArgs: [sessionId],
        );
      });
    } catch (error) {
      if (newRelativePath != oldRelativePath) {
        await store.deleteRelativeFile(newRelativePath);
      }
      throw mapDatabaseException(error);
    }

    if (oldRelativePath != newRelativePath) {
      await store.deleteRelativeFile(oldRelativePath);
    }
  }

  @override
  Future<Report> finalize({
    required String sessionId,
    required String title,
    String? summary,
  }) async {
    final trimmedTitle = title.trim().isEmpty
        ? 'Orthodontic Analysis Report'
        : title.trim();

    try {
      final db = _appDatabase.database;
      return await db.transaction((txn) async {
        final sessionRows = await txn.query(
          'session',
          columns: const ['id'],
          where: 'id = ?',
          whereArgs: [sessionId],
          limit: 1,
        );
        if (sessionRows.isEmpty) {
          throw const AppDatabaseException('Session record was not found.');
        }

        final countRows = await txn.rawQuery(
          'SELECT COUNT(*) AS cnt FROM measurement WHERE session_id = ?',
          [sessionId],
        );
        final measurementCount = (countRows.first['cnt'] as num?)?.toInt() ?? 0;
        if (measurementCount == 0) {
          throw const AppDatabaseException(
            'Cannot finalize a report without recorded measurements.',
          );
        }

        final nowIso = TimeUtils.nowUtcIso();
        final nowDt = DateTime.parse(nowIso);

        await txn.update(
          'session',
          {
            'status': 'final',
            'finalized_at': nowIso,
            'summary': summary?.trim().isEmpty ?? true ? null : summary!.trim(),
            'updated_at': nowIso,
          },
          where: 'id = ?',
          whereArgs: [sessionId],
        );

        final existingReport = await txn.query(
          'report',
          where: 'session_id = ?',
          whereArgs: [sessionId],
          limit: 1,
        );

        if (existingReport.isEmpty) {
          final report = Report(
            id: generateUuidV4(),
            sessionId: sessionId,
            title: trimmedTitle,
            status: ReportStatus.finalized,
            createdAt: nowDt,
            updatedAt: nowDt,
          );
          await txn.insert('report', report.toMap());
          return report;
        } else {
          final existing = Report.fromMap(existingReport.first);
          final updated = Report(
            id: existing.id,
            sessionId: sessionId,
            title: trimmedTitle,
            status: ReportStatus.finalized,
            pdfPath: existing.pdfPath,
            createdAt: existing.createdAt,
            updatedAt: nowDt,
          );
          await txn.update(
            'report',
            {
              'title': updated.title,
              'status': ReportStatus.finalized.dbValue,
              'updated_at': nowIso,
            },
            where: 'id = ?',
            whereArgs: [existing.id],
          );
          return updated;
        }
      });
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> delete(String sessionId) async {
    try {
      final db = _appDatabase.database;
      final rows = await db.query(
        'session',
        columns: const ['patient_id'],
        where: 'id = ?',
        whereArgs: [sessionId],
        limit: 1,
      );
      final patientId =
          rows.isNotEmpty ? rows.first['patient_id'] as String : null;

      await db.delete(
        'session',
        where: 'id = ?',
        whereArgs: [sessionId],
      );

      if (patientId != null) {
        await _appDatabase.fileStore.deleteSessionFolder(
          patientId: patientId,
          sessionId: sessionId,
        );
      }
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<List<PatientSession>> drafts() async {
    try {
      final rows = await _appDatabase.database.query(
        'session',
        where: "status = 'draft'",
        orderBy: 'updated_at DESC',
      );
      return rows.map(PatientSession.fromMap).toList();
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }
}
