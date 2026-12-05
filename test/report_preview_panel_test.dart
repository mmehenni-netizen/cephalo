import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odf_ai/features/reports/data/demo_reports.dart';
import 'package:odf_ai/features/reports/data/report.dart';
import 'package:odf_ai/features/reports/widgets/report_preview_panel.dart';

void main() {
  testWidgets('demo report can be exported as PDF', (
    WidgetTester tester,
  ) async {
    final detail = demoReportDetails[1];
    ReportDetail? exported;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 900,
            child: ReportPreviewPanel(
              detail: detail,
              onExportPdf: (value) => exported = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Export PDF'));
    await tester.pump();

    expect(exported, same(detail));
  });
}
