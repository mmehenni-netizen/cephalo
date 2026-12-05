import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import 'package:odf_ai/features/reports/data/report.dart';

abstract class SessionRepository {
  Future<PatientSession> createDraft({
    required String patientId,
    required String sourceImagePath,
    required int widthPx,
    required int heightPx,
  });

  Future<PatientSession?> getById(String id);

  Future<List<PatientSession>> listForPatient(String patientId);

  Future<void> saveLandmarks({
    required String sessionId,
    required Map<String, Offset01> landmarks,
    required String source,
  });

  Future<void> setCalibration({
    required String sessionId,
    double? mmPerPixel,
  });

  Future<void> replaceMeasurements(
    String sessionId,
    List<MeasurementRecord> items,
  );

  Future<void> replaceFindings(String sessionId, List<String> findings);

  Future<void> replaceImage({
    required String sessionId,
    required String newSourceImagePath,
    required int widthPx,
    required int heightPx,
  });

  Future<Report> finalize({
    required String sessionId,
    required String title,
    String? summary,
  });

  Future<void> delete(String sessionId);

  Future<List<PatientSession>> drafts();
}
