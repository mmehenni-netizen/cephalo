import 'patient.dart';

abstract class PatientRepository {
  Future<List<PatientSummary>> search({String query = ''});
  Future<PatientSummary?> getById(String id);
  Future<Patient> create({
    required String fullName,
    String familyName = '',
    String address = '',
    required String gender,
    String? birthDate,
  });
  Future<Patient> update(Patient patient);
  Future<void> delete(String id);
  Future<List<PatientSummary>> recent({int limit = 5});
}
