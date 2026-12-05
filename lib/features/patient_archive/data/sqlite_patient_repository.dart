import 'package:odf_ai/core/database/app_database.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/database/id_generator.dart';
import 'package:odf_ai/core/database/time_utils.dart';
import 'patient.dart';
import 'patient_repository.dart';

class SqlitePatientRepository implements PatientRepository {
  SqlitePatientRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  void _validateFields({
    required String fullName,
    String familyName = '',
    String address = '',
    required String gender,
    String? birthDate,
  }) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty || trimmed.length > 150) {
      throw const AppDatabaseException(
        'Patient name must be between 1 and 150 characters.',
      );
    }
    if (gender != 'M' && gender != 'F') {
      throw const AppDatabaseException("Gender must be 'M' or 'F'.");
    }
    if (familyName.trim().length > 150) {
      throw const AppDatabaseException(
        'Family name must be 150 characters or fewer.',
      );
    }
    if (address.trim().length > 500) {
      throw const AppDatabaseException(
        'Address must be 500 characters or fewer.',
      );
    }
    if (birthDate != null &&
        birthDate.isNotEmpty &&
        !TimeUtils.isValidYmd(birthDate)) {
      throw const AppDatabaseException(
        'Birth date must use YYYY-MM-DD format.',
      );
    }
  }

  @override
  Future<List<PatientSummary>> search({String query = ''}) async {
    try {
      final db = _appDatabase.database;
      final trimmed = query.trim();
      final List<Map<String, Object?>> rows;
      if (trimmed.isEmpty) {
        rows = await db.query(
          'v_patient_summary',
          orderBy: 'full_name COLLATE NOCASE ASC',
        );
      } else {
        final escaped = TimeUtils.escapeLike(trimmed);
        rows = await db.query(
          'v_patient_summary',
          where:
              r"(full_name LIKE ? ESCAPE '\' COLLATE NOCASE OR id LIKE ? ESCAPE '\')",
          whereArgs: ['%$escaped%', '$escaped%'],
          orderBy: 'full_name COLLATE NOCASE ASC',
        );
      }
      return rows.map(PatientSummary.fromMap).toList();
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<PatientSummary?> getById(String id) async {
    try {
      final rows = await _appDatabase.database.query(
        'v_patient_summary',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return PatientSummary.fromMap(rows.first);
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<Patient> create({
    required String fullName,
    String familyName = '',
    String address = '',
    required String gender,
    String? birthDate,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedBirth = (birthDate != null && birthDate.trim().isNotEmpty)
        ? birthDate.trim()
        : null;
    _validateFields(
      fullName: normalizedName,
      familyName: familyName,
      address: address,
      gender: gender,
      birthDate: normalizedBirth,
    );

    final now = TimeUtils.nowUtcIso();
    final parsedNow = DateTime.parse(now);
    final patient = Patient(
      id: generateUuidV4(),
      fullName: normalizedName,
      familyName: familyName.trim(),
      address: address.trim(),
      gender: gender,
      birthDate: TimeUtils.parseYmd(normalizedBirth),
      createdAt: parsedNow,
      updatedAt: parsedNow,
    );

    try {
      await _appDatabase.database.insert('patient', patient.toMap());
      return patient;
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<Patient> update(Patient patient) async {
    final normalizedName = patient.fullName.trim();
    final normalizedFamilyName = patient.familyName.trim();
    final normalizedAddress = patient.address.trim();
    final normalizedBirth = patient.birthDateYmd;
    _validateFields(
      fullName: normalizedName,
      familyName: normalizedFamilyName,
      address: normalizedAddress,
      gender: patient.gender,
      birthDate: normalizedBirth,
    );

    final nowIso = TimeUtils.nowUtcIso();
    final updated = patient.copyWith(
      fullName: normalizedName,
      familyName: normalizedFamilyName,
      address: normalizedAddress,
      updatedAt: DateTime.parse(nowIso),
    );

    try {
      final affected = await _appDatabase.database.update(
        'patient',
        {
          'full_name': updated.fullName,
          'family_name': updated.familyName,
          'address': updated.address,
          'gender': updated.gender,
          'birth_date': updated.birthDateYmd,
          'updated_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      if (affected == 0) {
        throw const AppDatabaseException('Patient record was not found.');
      }
      return updated;
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _appDatabase.database.delete(
        'patient',
        where: 'id = ?',
        whereArgs: [id],
      );
      await _appDatabase.fileStore.deletePatientFolder(id);
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }

  @override
  Future<List<PatientSummary>> recent({int limit = 5}) async {
    try {
      final rows = await _appDatabase.database.rawQuery(
        '''
        SELECT
          v.id, v.full_name, v.gender, v.birth_date, v.created_at, v.updated_at,
          v.session_count, v.last_session_date
        FROM v_patient_summary v
        LEFT JOIN session s ON s.patient_id = v.id
        GROUP BY v.id
        ORDER BY COALESCE(MAX(s.updated_at), v.updated_at) DESC
        LIMIT ?
        ''',
        [limit],
      );
      return rows.map(PatientSummary.fromMap).toList();
    } catch (error) {
      throw mapDatabaseException(error);
    }
  }
}
