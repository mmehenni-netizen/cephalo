import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'report.dart';

/// Generates a PDF and saves it locally; it is not automatically shared.
class PdfReportService {
  const PdfReportService();

  Future<String> export(ReportDetail detail) async {
    final document = pw.Document(title: detail.report.title, author: 'Cephalo');
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (_) => pw.Text(
          'Cephalo · CEPHALOMETRIC REPORT',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        build: (_) => [
          pw.SizedBox(height: 16),
          pw.Text(
            detail.report.title,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            '${detail.patient.fullName}  ·  ${detail.session.sessionDate}  ·  ${detail.session.widthPx} x ${detail.session.heightPx} px',
          ),
          pw.SizedBox(height: 18),
          if (detail.patient.familyName.isNotEmpty ||
              detail.patient.address.isNotEmpty)
            pw.Text(
              [
                if (detail.patient.familyName.isNotEmpty)
                  'Family name: ${detail.patient.familyName}',
                if (detail.patient.address.isNotEmpty)
                  'Address: ${detail.patient.address}',
              ].join(' / '),
            ),
          pw.Text(
            'Analysis summary',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(detail.session.summary ?? 'No summary recorded.'),
          if (detail.session.findings.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Findings',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            ...detail.session.findings.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.only(top: 4),
                child: pw.Text('• $item'),
              ),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            'Measurements and angles',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headers: const ['Code', 'Measurement', 'Value', 'Unit'],
            data: detail.session.measurements
                .map(
                  (item) => [
                    item.code,
                    item.label,
                    item.label.contains('(Unavailable)')
                        ? 'Unavailable'
                        : item.value.toStringAsFixed(2),
                    item.label.contains('(Unavailable)') ? '—' : item.unit,
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue50),
            cellPadding: const pw.EdgeInsets.all(6),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Automated analysis requires professional review. Calibration should be verified before interpreting distances.',
          ),
        ],
      ),
    );
    final bytes = await document.save();
    final root = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(root.path, 'odf_ai_reports'));
    await folder.create(recursive: true);
    final safeId = detail.report.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(p.join(folder.path, '$safeId.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
