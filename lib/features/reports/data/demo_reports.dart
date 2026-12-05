import 'package:odf_ai/features/patient_archive/data/patient.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import 'report.dart';

/// Sample reports kept strictly in memory only; never persisted to SQLite.
final List<ReportDetail> demoReportDetails = [
  ReportDetail(
    isDemo: true,
    demoImageAsset: 'assets/images/radiograph.png',
    report: Report(
      id: 'demo-rep-001',
      sessionId: 'demo-ses-001',
      title: 'Cephalometric Analysis Report (Demo)',
      status: ReportStatus.finalized,
      createdAt: DateTime.utc(2026, 3, 18),
      updatedAt: DateTime.utc(2026, 3, 18),
    ),
    patient: PatientSummary(
      id: 'DEMO-001',
      fullName: 'Demo Patient A',
      gender: 'F',
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 3, 18),
      sessionCount: 2,
      lastSessionDate: DateTime(2026, 3, 18),
    ),
    session: PatientSession(
      id: 'demo-ses-001',
      patientId: 'DEMO-001',
      sessionDate: '2026-03-18',
      status: SessionStatus.finalized,
      summary:
          'Sample cephalometric analysis summary for demonstration purposes only. '
          'Skeletal and dental reference angles are within expected demo ranges.',
      originalImagePath: 'assets/images/radiograph.png',
      widthPx: 1200,
      heightPx: 1000,
      landmarksSource: LandmarksSource.ai,
      createdAt: DateTime.utc(2026, 3, 18),
      updatedAt: DateTime.utc(2026, 3, 18),
      finalizedAt: DateTime.utc(2026, 3, 18),
      measurements: const [
        MeasurementRecord(
          sessionId: 'demo-ses-001',
          code: 'SNA',
          label: 'SNA Angle',
          value: 82.0,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-001',
          code: 'SNB',
          label: 'SNB Angle',
          value: 79.5,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-001',
          code: 'ANB',
          label: 'ANB Angle',
          value: 2.5,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-001',
          code: 'SN_MP',
          label: 'Mandibular Plane (SN-MP)',
          value: 32.4,
          unit: 'deg',
        ),
      ],
      findings: const [
        'Demo finding: Skeletal and dental measurements within sample demo ranges.',
      ],
    ),
  ),
  ReportDetail(
    isDemo: true,
    demoImageAsset: null,
    report: Report(
      id: 'demo-rep-002',
      sessionId: 'demo-ses-002',
      title: 'Follow-up Cephalometric Report (Demo)',
      status: ReportStatus.finalized,
      createdAt: DateTime.utc(2026, 2, 11),
      updatedAt: DateTime.utc(2026, 2, 11),
    ),
    patient: PatientSummary(
      id: 'DEMO-002',
      fullName: 'Demo Patient B with a Very Long Placeholder Name',
      gender: 'M',
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 2, 11),
      sessionCount: 1,
      lastSessionDate: DateTime(2026, 2, 11),
    ),
    session: PatientSession(
      id: 'demo-ses-002',
      patientId: 'DEMO-002',
      sessionDate: '2026-02-11',
      status: SessionStatus.finalized,
      summary:
          'Sample follow-up demonstration report without an attached radiograph image.',
      originalImagePath: '',
      widthPx: 1200,
      heightPx: 1000,
      mmPerPixel: 0.1,
      landmarksSource: LandmarksSource.ai,
      createdAt: DateTime.utc(2026, 2, 11),
      updatedAt: DateTime.utc(2026, 2, 11),
      finalizedAt: DateTime.utc(2026, 2, 11),
      measurements: const [
        MeasurementRecord(
          sessionId: 'demo-ses-002',
          code: 'SNA',
          label: 'SNA Angle',
          value: 80.2,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-002',
          code: 'SNB',
          label: 'SNB Angle',
          value: 76.0,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-002',
          code: 'ANB',
          label: 'ANB Angle',
          value: 4.2,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-002',
          code: 'OVERJET',
          label: 'Overjet',
          value: 4.8,
          unit: 'mm',
        ),
      ],
    ),
  ),
  ReportDetail(
    isDemo: true,
    demoImageAsset: 'assets/images/radiograph.png',
    report: Report(
      id: 'demo-rep-003',
      sessionId: 'demo-ses-003',
      title: 'Baseline Cephalometric Report (Demo)',
      status: ReportStatus.finalized,
      createdAt: DateTime.utc(2025, 11, 4),
      updatedAt: DateTime.utc(2025, 11, 4),
    ),
    patient: PatientSummary(
      id: 'DEMO-001',
      fullName: 'Demo Patient A',
      gender: 'F',
      createdAt: DateTime.utc(2025, 11, 4),
      updatedAt: DateTime.utc(2025, 11, 4),
      sessionCount: 2,
      lastSessionDate: DateTime(2026, 3, 18),
    ),
    session: PatientSession(
      id: 'demo-ses-003',
      patientId: 'DEMO-001',
      sessionDate: '2025-11-04',
      status: SessionStatus.finalized,
      summary:
          'Initial baseline demonstration report with sample landmark measurements.',
      originalImagePath: 'assets/images/radiograph.png',
      widthPx: 1200,
      heightPx: 1000,
      landmarksSource: LandmarksSource.ai,
      createdAt: DateTime.utc(2025, 11, 4),
      updatedAt: DateTime.utc(2025, 11, 4),
      finalizedAt: DateTime.utc(2025, 11, 4),
      measurements: const [
        MeasurementRecord(
          sessionId: 'demo-ses-003',
          code: 'SNA',
          label: 'SNA Angle',
          value: 81.6,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-003',
          code: 'SNB',
          label: 'SNB Angle',
          value: 78.8,
          unit: 'deg',
        ),
        MeasurementRecord(
          sessionId: 'demo-ses-003',
          code: 'ANB',
          label: 'ANB Angle',
          value: 2.8,
          unit: 'deg',
        ),
      ],
    ),
  ),
];

List<ReportListItem> get demoReportListItems => [
      for (final d in demoReportDetails)
        ReportListItem(
          id: d.report.id,
          sessionId: d.session.id,
          patientId: d.patient.id,
          patientName: d.patient.fullName,
          sessionDate: d.session.sessionDate,
          title: d.report.title,
          status: d.report.status,
          createdAt: d.report.createdAt,
          isDemo: true,
        ),
    ];

ReportDetail? findDemoReportDetail(String id) =>
    demoReportDetails.where((d) => d.report.id == id).firstOrNull;
