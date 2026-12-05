import 'package:odf_ai/core/database/app_database.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/database/time_utils.dart';
import 'package:odf_ai/features/patient_archive/data/patient.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import 'report.dart';
import 'report_repository.dart';

class SqliteReportRepository implements ReportRepository {
  SqliteReportRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  @override
  Future<List<ReportListItem>> search({
    String query = '',
    String? patientId,
    bool newestFirst = true,
  }) async {
    try {
      final whereParts = <String>[];
      final args = <Object?>[];

      if (patientId != null && patientId.trim().isNotEmpty) {
        whereParts.add('p.id = ?');
        args.add(patientId.trim());
      }

      final trimmed = query.trim();
      if (trimmed.isNotEmpty) {
        final escaped = TimeUtils.escapeLike(trimmed);
        whereParts.add(
          r"(p.full_name LIKE ? ESCAPE '\' COLLATE NOCASE OR p.id LIKE ? ESCAPE '\' OR r.title LIKE ? ESCAPE '\' COLLATE NOCASE)",
        );
        args.addAll(['%$escaped%', '$escaped%', '%$escaped%']);
      }

      final whereClause = whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
      final direction = newestFirst ? 'DESC' : 'ASC';

      final rows = await _appDatabase.database.rawQuery(
        '''
        SELECT
          r.id, r.session_id, r.title, r.status, r.created_at,
          s.session_date,
          p.id AS patient_id, p.full_name AS patient_name
        FROM report r
        JOIN session s ON s.id = r.session_id
        JOIN patient p ON p.id = s.patient_id
        $whereClause
        ORDER BY s.session_date $direction, r.created_at $direction
        ''',
        args,
      );

      return rows.map(ReportListItem.fromMap).toList();
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<ReportDetail?> getById(String id) async {
    try {
      final db = _appDatabase.database;
      final reportRows = await db.query(
        'report',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (reportRows.isEmpty) return null;
      final report = Report.fromMap(reportRows.first);

      final sessionRows = await db.query(
        'session',
        where: 'id = ?',
        whereArgs: [report.sessionId],
        limit: 1,
      );
      if (sessionRows.isEmpty) return null;

      final patientId = sessionRows.first['patient_id'] as String;
      final patientRows = await db.query(
        'v_patient_summary',
        where: 'id = ?',
        whereArgs: [patientId],
        limit: 1,
      );
      if (patientRows.isEmpty) return null;

      final measurementRows = await db.query(
        'measurement',
        where: 'session_id = ?',
        whereArgs: [report.sessionId],
        orderBy: 'id ASC',
      );
      final findingRows = await db.query(
        'finding',
        where: 'session_id = ?',
        whereArgs: [report.sessionId],
        orderBy: 'position ASC',
      );

      final session = PatientSession.fromMap(
        sessionRows.first,
        measurements: measurementRows.map(MeasurementRecord.fromMap).toList(),
        findings: findingRows.map((r) => r['text'] as String).toList(),
      );

      return ReportDetail(
        report: report,
        patient: PatientSummary.fromMap(patientRows.first),
        session: session,
      );
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> setPdfPath({
    required String reportId,
    required String pdfPath,
  }) async {
    try {
      final updated = await _appDatabase.database.update(
        'report',
        {
          'pdf_path': pdfPath,
          'updated_at': TimeUtils.nowUtcIso(),
        },
        where: 'id = ?',
        whereArgs: [reportId],
      );
      if (updated == 0) {
        throw const AppDatabaseException('Report record was not found.');
      }
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> delete(String reportId) async {
    try {
      await _appDatabase.database.delete(
        'report',
        where: 'id = ?',
        whereArgs: [reportId],
      );
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }
}
