import 'report.dart';

abstract class ReportRepository {
  Future<List<ReportListItem>> search({
    String query = '',
    String? patientId,
    bool newestFirst = true,
  });
  Future<ReportDetail?> getById(String id);
  Future<void> setPdfPath({required String reportId, required String pdfPath});
  Future<void> delete(String reportId);
}
