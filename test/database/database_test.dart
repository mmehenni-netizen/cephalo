import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:odf_ai/core/database/app_database.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/database/file_store.dart';
import 'package:odf_ai/core/database/time_utils.dart';
import 'package:odf_ai/features/ai_analysis/data/sqlite_session_repository.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import 'package:odf_ai/features/patient_archive/data/sqlite_patient_repository.dart';
import 'package:odf_ai/features/reports/data/sqlite_report_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;
  late FileStore fileStore;
  late AppDatabase appDb;
  late SqlitePatientRepository patientRepo;
  late SqliteSessionRepository sessionRepo;
  late SqliteReportRepository reportRepo;

  setUp(() async {
    AppDatabase.initDesktopFactory();
    tempDir = await Directory.systemTemp.createTemp('odf_ai_db_test_');
    fileStore = FileStore(rootDirectory: tempDir);
    appDb = await AppDatabase.openForTesting(fileStore: fileStore);
    patientRepo = SqlitePatientRepository(appDatabase: appDb);
    sessionRepo = SqliteSessionRepository(appDatabase: appDb);
    reportRepo = SqliteReportRepository(appDatabase: appDb);
  });

  tearDown(() async {
    await appDb.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<String> createTempImage(String name) async {
    final file = File(p.join(tempDir.path, name));
    await file.writeAsBytes([1, 2, 3, 4]);
    return file.path;
  }

  test('migration 1 creates all tables, indexes and v_patient_summary view', () async {
    final objects = await appDb.database.query(
      'sqlite_master',
      columns: const ['type', 'name'],
    );
    final namesByType = <String, Set<String>>{};
    for (final row in objects) {
      final type = row['type'] as String;
      final name = row['name'] as String;
      namesByType.putIfAbsent(type, () => <String>{}).add(name);
    }

    expect(
      namesByType['table'],
      containsAll([
        'patient',
        'session',
        'measurement',
        'finding',
        'report',
        'app_setting',
      ]),
    );
    expect(
      namesByType['index'],
      containsAll([
        'idx_patient_name',
        'idx_session_patient',
        'idx_session_status',
        'idx_measurement_code',
        'idx_report_created',
      ]),
    );
    expect(namesByType['view'], contains('v_patient_summary'));
  });

  test('patient create and search by name, short ID prefix, full UUID, and LIKE specials', () async {
    final alice = await patientRepo.create(
      fullName: 'Alice 100%_Match',
      gender: 'F',
      birthDate: '2011-04-15',
    );
    final bob = await patientRepo.create(
      fullName: 'Bob Normal',
      gender: 'M',
    );

    final byName = await patientRepo.search(query: 'alice');
    expect(byName.map((p) => p.id), [alice.id]);

    final byShortId = await patientRepo.search(query: alice.shortId);
    expect(byShortId.map((p) => p.id), [alice.id]);

    final byFullUuid = await patientRepo.search(query: bob.id);
    expect(byFullUuid.map((p) => p.id), [bob.id]);

    final byPercent = await patientRepo.search(query: '100%');
    expect(byPercent.map((p) => p.id), [alice.id]);

    final byUnderscore = await patientRepo.search(query: '%_Match');
    expect(byUnderscore.map((p) => p.id), [alice.id]);
  });

  test('cascade delete removes sessions, measurements, findings, reports, and files', () async {
    final patient = await patientRepo.create(fullName: 'Cascade Test', gender: 'F');
    final sourceImg = await createTempImage('xray.png');
    final session = await sessionRepo.createDraft(
      patientId: patient.id,
      sourceImagePath: sourceImg,
      widthPx: 1200,
      heightPx: 900,
    );

    await sessionRepo.replaceMeasurements(session.id, [
      MeasurementRecord(
        sessionId: session.id,
        code: 'SNA',
        label: 'SNA Angle',
        value: 82.0,
        unit: 'deg',
      ),
    ]);
    await sessionRepo.replaceFindings(session.id, ['Normal skeletal pattern']);
    final report = await sessionRepo.finalize(
      sessionId: session.id,
      title: 'Test Report',
      summary: 'Summary',
    );

    expect(fileStore.resolveExistingFile(session.originalImagePath), isNotNull);
    expect(await reportRepo.getById(report.id), isNotNull);

    await patientRepo.delete(patient.id);

    expect(await patientRepo.getById(patient.id), isNull);
    expect(await sessionRepo.getById(session.id), isNull);
    expect(await reportRepo.getById(report.id), isNull);
    expect(fileStore.resolveExistingFile(session.originalImagePath), isNull);

    final measurementsCount = await appDb.database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM measurement WHERE session_id = ?',
      [session.id],
    );
    final findingsCount = await appDb.database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM finding WHERE session_id = ?',
      [session.id],
    );
    expect((measurementsCount.first['cnt'] as num).toInt(), 0);
    expect((findingsCount.first['cnt'] as num).toInt(), 0);
  });

  test('finalize is atomic: failure leaves session as draft with no report', () async {
    final patient = await patientRepo.create(fullName: 'Atomic Test', gender: 'M');
    final sourceImg = await createTempImage('atomic.jpg');
    final draft = await sessionRepo.createDraft(
      patientId: patient.id,
      sourceImagePath: sourceImg,
      widthPx: 800,
      heightPx: 600,
    );

    await expectLater(
      sessionRepo.finalize(
        sessionId: draft.id,
        title: 'Should Fail',
        summary: 'Missing measurements',
      ),
      throwsA(isA<AppDatabaseException>()),
    );

    final reloaded = await sessionRepo.getById(draft.id);
    expect(reloaded, isNotNull);
    expect(reloaded!.status, SessionStatus.draft);
    expect(reloaded.finalizedAt, isNull);

    final reports = await reportRepo.search(patientId: patient.id);
    expect(reports, isEmpty);
  });

  test('session CHECK rejects final status without finalized_at', () async {
    final patient = await patientRepo.create(fullName: 'Check Constraint', gender: 'F');
    final now = TimeUtils.nowUtcIso();

    await expectLater(
      appDb.database.insert('session', {
        'id': '11111111-1111-4111-8111-111111111111',
        'patient_id': patient.id,
        'session_date': '2026-04-01',
        'status': 'final',
        'original_image_path': 'patients/${patient.id}/s1/original.png',
        'width_px': 1000,
        'height_px': 800,
        'landmarks_source': 'none',
        'landmarks': '{}',
        'created_at': now,
        'updated_at': now,
        'finalized_at': null,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('replaceImage resets landmarks and measurements and deletes old image', () async {
    final patient = await patientRepo.create(fullName: 'Replace Test', gender: 'M');
    final firstImg = await createTempImage('first.png');
    final secondImg = await createTempImage('second.jpg');

    final draft = await sessionRepo.createDraft(
      patientId: patient.id,
      sourceImagePath: firstImg,
      widthPx: 1000,
      heightPx: 800,
    );
    await sessionRepo.saveLandmarks(
      sessionId: draft.id,
      landmarks: const {'S': Offset01(x: 0.4, y: 0.5)},
      source: 'manual',
    );
    await sessionRepo.replaceMeasurements(draft.id, [
      MeasurementRecord(
        sessionId: draft.id,
        code: 'SNA',
        label: 'SNA Angle',
        value: 81.5,
        unit: 'deg',
      ),
    ]);

    await sessionRepo.replaceImage(
      sessionId: draft.id,
      newSourceImagePath: secondImg,
      widthPx: 1400,
      heightPx: 1100,
    );

    final updated = await sessionRepo.getById(draft.id);
    expect(updated, isNotNull);
    expect(updated!.landmarks, isEmpty);
    expect(updated.landmarksSource, LandmarksSource.none);
    expect(updated.measurements, isEmpty);
    expect(updated.widthPx, 1400);
    expect(updated.heightPx, 1100);
    expect(updated.originalImagePath.endsWith('original.jpg'), isTrue);
    expect(fileStore.resolveExistingFile(draft.originalImagePath), isNull);
    expect(fileStore.resolveExistingFile(updated.originalImagePath), isNotNull);
  });
}
