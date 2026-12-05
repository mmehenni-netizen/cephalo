import 'dart:async';

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/state/app_state.dart';
import '../data/demo_reports.dart';
import '../data/report.dart';
import '../data/pdf_report_service.dart';
import '../widgets/report_filters.dart';
import '../widgets/report_list_panel.dart';
import '../widgets/report_preview_panel.dart';
import '../widgets/reports_header.dart';
import '../widgets/reports_layout.dart';

class ReportsView extends StatefulWidget {
  const ReportsView({super.key});

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  String _query = '';
  String? _patientId;
  bool _newestFirst = true;
  bool _showDemoReports = false;
  String? _selectedId;

  List<ReportListItem> _realReports = const [];
  List<PatientFilterOption> _patientOptions = const [];
  ReportDetail? _selectedDetail;
  bool _listLoading = true;
  bool _detailLoading = false;
  String? _listError;
  String? _detailError;

  Timer? _debounce;
  int _listSeq = 0;
  int _detailSeq = 0;
  int _lastRevision = -1;
  String? _appliedNavReportId;
  String? _appliedNavPatientId;

  Future<void> _exportPdf(ReportDetail detail) async {
    final reports = detail.isDemo ? null : AppStateScope.of(context).reports;
    try {
      final path = await const PdfReportService().export(detail);
      if (reports != null) {
        await reports.setPdfPath(reportId: detail.report.id, pdfPath: path);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF exported and saved to $path')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not export PDF: $error')));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    var shouldReload = false;

    if (appState.selectedReportId != _appliedNavReportId ||
        appState.selectedReportPatientId != _appliedNavPatientId) {
      _appliedNavReportId = appState.selectedReportId;
      _appliedNavPatientId = appState.selectedReportPatientId;
      _selectedId = _appliedNavReportId;
      _patientId = _appliedNavPatientId;
      shouldReload = true;
    }

    if (_lastRevision != appState.dataRevision) {
      _lastRevision = appState.dataRevision;
      shouldReload = true;
    }

    if (shouldReload) {
      _loadReports();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _loadReports);
  }

  Future<void> _loadReports() async {
    final seq = ++_listSeq;
    final appState = AppStateScope.of(context);

    setState(() {
      _listLoading = true;
      _listError = null;
    });

    try {
      final results = await Future.wait([
        appState.reports.search(
          query: _query,
          patientId: _patientId,
          newestFirst: _newestFirst,
        ),
        appState.patients.search(),
      ]);
      if (!mounted || seq != _listSeq) return;

      final real = results[0] as List<ReportListItem>;
      final patients = results[1] as List<dynamic>;
      final options = <PatientFilterOption>[
        for (final p in patients)
          (id: p.id as String, name: p.fullName as String),
      ];

      setState(() {
        _realReports = real;
        _patientOptions = options;
        _listLoading = false;
      });

      final merged = _mergedReports();
      final nextSelected =
          merged.where((r) => r.id == _selectedId).firstOrNull ??
          merged.firstOrNull;
      if (nextSelected?.id != _selectedId ||
          _selectedDetail?.report.id != nextSelected?.id) {
        _selectedId = nextSelected?.id;
        _loadDetail(nextSelected);
      } else if (nextSelected == null) {
        setState(() => _selectedDetail = null);
      }
    } on AppDatabaseException catch (e) {
      if (!mounted || seq != _listSeq) return;
      setState(() {
        _listError = e.message;
        _listLoading = false;
      });
    } catch (_) {
      if (!mounted || seq != _listSeq) return;
      setState(() {
        _listError = 'Could not load reports.';
        _listLoading = false;
      });
    }
  }

  List<ReportListItem> _mergedReports() {
    if (!_showDemoReports) return _realReports;

    final query = _query.trim().toLowerCase();
    final filteredDemo =
        demoReportListItems.where((r) {
          if (_patientId != null && r.patientId != _patientId) return false;
          return '${r.patientName} ${r.patientId} ${r.title}'
              .toLowerCase()
              .contains(query);
        }).toList()..sort(
          (a, b) => _newestFirst
              ? b.sessionDate.compareTo(a.sessionDate)
              : a.sessionDate.compareTo(b.sessionDate),
        );

    return [..._realReports, ...filteredDemo];
  }

  Future<void> _loadDetail(ReportListItem? item) async {
    final seq = ++_detailSeq;
    if (item == null) {
      setState(() {
        _selectedDetail = null;
        _detailLoading = false;
        _detailError = null;
      });
      return;
    }

    if (item.isDemo) {
      setState(() {
        _selectedDetail = findDemoReportDetail(item.id);
        _detailLoading = false;
        _detailError = null;
      });
      return;
    }

    final appState = AppStateScope.of(context);
    setState(() {
      _detailLoading = true;
      _detailError = null;
    });

    try {
      final detail = await appState.reports.getById(item.id);
      if (!mounted || seq != _detailSeq) return;
      setState(() {
        _selectedDetail = detail;
        _detailLoading = false;
      });
    } on AppDatabaseException catch (e) {
      if (!mounted || seq != _detailSeq) return;
      setState(() {
        _detailError = e.message;
        _detailLoading = false;
      });
    } catch (_) {
      if (!mounted || seq != _detailSeq) return;
      setState(() {
        _detailError = 'Could not load report details.';
        _detailLoading = false;
      });
    }
  }

  List<PatientFilterOption> _allFilterOptions() {
    if (!_showDemoReports) return _patientOptions;
    final seen = {for (final p in _patientOptions) p.id};
    return [
      ..._patientOptions,
      for (final d in demoReportDetails)
        if (seen.add(d.patient.id))
          (id: d.patient.id, name: '${d.patient.fullName} (Demo)'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final reports = _mergedReports();
    final hasAnyReports = _realReports.isNotEmpty || _showDemoReports;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final spacing =
              constraints.maxWidth < 600 || constraints.maxHeight < 500
              ? AppConstants.spacingMedium
              : AppConstants.spacingLarge;
          return Padding(
            padding: EdgeInsets.all(spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ReportsHeader(),
                SizedBox(height: spacing),
                Expanded(
                  child: ReportsLayout(
                    list: ReportListPanel(
                      filters: ReportFilters(
                        patients: _allFilterOptions(),
                        patientId: _patientId,
                        newestFirst: _newestFirst,
                        showDemoReports: _showDemoReports,
                        onSearch: _onSearchChanged,
                        onPatient: (v) {
                          setState(() => _patientId = v);
                          _loadReports();
                        },
                        onSort: (v) {
                          setState(() => _newestFirst = v);
                          _loadReports();
                        },
                        onToggleDemo: (v) {
                          setState(() => _showDemoReports = v);
                          final merged = _mergedReports();
                          final selected =
                              merged
                                  .where((r) => r.id == _selectedId)
                                  .firstOrNull ??
                              merged.firstOrNull;
                          _selectedId = selected?.id;
                          _loadDetail(selected);
                        },
                      ),
                      reports: reports,
                      isLoading: _listLoading,
                      errorMessage: _listError,
                      onRetry: _loadReports,
                      hasAnyReports: hasAnyReports,
                      selectedId: _selectedId,
                      onSelected: (r) {
                        setState(() => _selectedId = r.id);
                        _loadDetail(r);
                      },
                      onStartAnalysis: () => appState.openAiAnalysis(),
                    ),
                    preview: ReportPreviewPanel(
                      detail: _selectedDetail,
                      fileStore: appState.fileStore,
                      isLoading: _detailLoading,
                      errorMessage: _detailError,
                      onRetry: () {
                        final selected = reports
                            .where((r) => r.id == _selectedId)
                            .firstOrNull;
                        _loadDetail(selected);
                      },
                      hasAnyReports: hasAnyReports,
                      onStartAnalysis: () => appState.openAiAnalysis(),
                      onExportPdf: _exportPdf,
                      onOpenSourceSession: (d) {
                        appState.openPatientDetails(
                          d.patient.id,
                          tabIndex: 0,
                          highlightSessionId: d.session.id,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
