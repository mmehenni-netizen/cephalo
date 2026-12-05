import 'package:odf_ai/core/database/time_utils.dart';
import 'package:odf_ai/features/patient_archive/data/patient.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';

enum ReportStatus {
  draft('draft', 'Draft'),
  finalized('final', 'Final');

  const ReportStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ReportStatus fromDb(String? raw) =>
      raw == 'final' ? ReportStatus.finalized : ReportStatus.draft;
}

class Report {
  const Report({
    required this.id,
    required this.sessionId,
    required this.title,
    this.status = ReportStatus.draft,
    this.pdfPath,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String sessionId;
  final String title;
  final ReportStatus status;
  final String? pdfPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Report.fromMap(Map<String, Object?> map) => Report(
        id: map['id'] as String,
        sessionId: map['session_id'] as String,
        title: map['title'] as String,
        status: ReportStatus.fromDb(map['status'] as String?),
        pdfPath: map['pdf_path'] as String?,
        createdAt: TimeUtils.parseIsoUtc(map['created_at'] as String?) ??
            DateTime.now().toUtc(),
        updatedAt: TimeUtils.parseIsoUtc(map['updated_at'] as String?) ??
            DateTime.now().toUtc(),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'session_id': sessionId,
        'title': title,
        'status': status.dbValue,
        'pdf_path': pdfPath,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}

class ReportListItem {
  const ReportListItem({
    required this.id,
    required this.sessionId,
    required this.patientId,
    required this.patientName,
    required this.sessionDate,
    required this.title,
    required this.status,
    required this.createdAt,
    this.isDemo = false,
  });

  final String id;
  final String sessionId;
  final String patientId;
  final String patientName;
  final String sessionDate;
  final String title;
  final ReportStatus status;
  final DateTime createdAt;
  final bool isDemo;

  String get dateLabel => TimeUtils.formatDisplayDate(sessionDate);

  String get shortPatientId =>
      patientId.length >= 8 ? patientId.substring(0, 8) : patientId;

  factory ReportListItem.fromMap(Map<String, Object?> map) => ReportListItem(
        id: map['id'] as String,
        sessionId: map['session_id'] as String,
        patientId: map['patient_id'] as String,
        patientName: map['patient_name'] as String,
        sessionDate: map['session_date'] as String,
        title: map['title'] as String,
        status: ReportStatus.fromDb(map['status'] as String?),
        createdAt: TimeUtils.parseIsoUtc(map['created_at'] as String?) ??
            DateTime.now().toUtc(),
      );
}

class ReportDetail {
  const ReportDetail({
    required this.report,
    required this.patient,
    required this.session,
    this.isDemo = false,
    this.demoImageAsset,
  });

  final Report report;
  final PatientSummary patient;
  final PatientSession session;
  final bool isDemo;
  final String? demoImageAsset;
}
