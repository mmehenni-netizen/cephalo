import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/state/app_state.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import 'package:odf_ai/features/reports/data/report.dart';
import 'package:odf_ai/features/ai_analysis/data/local_comparison_service.dart';
import '../data/patient.dart';
import '../data/patient_session.dart';
import '../widgets/add_patient_dialog.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/details_header.dart';
import '../widgets/details_tab.dart';
import '../widgets/reports_tab.dart';
import '../widgets/sessions_tab.dart';
import '../widgets/comparison_dialog.dart';

class PatientDetailsView extends StatefulWidget {
  const PatientDetailsView({
    super.key,
    required this.patientId,
    required this.onBack,
    this.initialTabIndex = 0,
    this.highlightedSessionId,
  });

  final String patientId;
  final VoidCallback onBack;
  final int initialTabIndex;
  final String? highlightedSessionId;

  @override
  State<PatientDetailsView> createState() => _PatientDetailsViewState();
}

class _PatientDetailsViewState extends State<PatientDetailsView> {
  PatientSummary? _patient;
  List<PatientSession> _sessions = const [];
  List<ReportListItem> _reports = const [];
  bool _loading = true;
  String? _error;
  int _loadSeq = 0;
  int _lastRevision = -1;
  String? _loadedPatientId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    if (_loadedPatientId != widget.patientId ||
        _lastRevision != appState.dataRevision) {
      _loadedPatientId = widget.patientId;
      _lastRevision = appState.dataRevision;
      _load();
    }
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    final appState = AppStateScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        appState.patients.getById(widget.patientId),
        appState.sessions.listForPatient(widget.patientId),
        appState.reports.search(patientId: widget.patientId),
      ]);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _patient = results[0] as PatientSummary?;
        _sessions = results[1] as List<PatientSession>;
        _reports = results[2] as List<ReportListItem>;
        _loading = false;
      });
    } on AppDatabaseException catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = 'Could not load patient details.';
        _loading = false;
      });
    }
  }

  Future<void> _edit(PatientSummary summary) async {
    final appState = AppStateScope.of(context);
    final input = await showDialog<PatientFormInput>(
      context: context,
      builder: (_) => AddPatientDialog(initialPatient: summary.toPatient()),
    );
    if (input == null || !mounted) return;

    try {
      await appState.patients.update(
        summary.toPatient().copyWith(
          fullName: input.fullName,
          familyName: input.familyName,
          address: input.address,
          gender: input.gender,
          birthDate: input.birthDate == null
              ? null
              : DateTime.tryParse(input.birthDate!),
          clearBirthDate: input.birthDate == null,
        ),
      );
      appState.notifyDataChanged();
    } on AppDatabaseException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack('Could not update patient.');
    }
  }

  Future<void> _delete(PatientSummary summary) async {
    final appState = AppStateScope.of(context);
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      patientName: summary.fullName,
    );
    if (!confirmed || !mounted) return;

    try {
      await appState.patients.delete(summary.id);
      if (!mounted) return;
      appState.closePatientDetails();
      appState.notifyDataChanged();
      _showSnack('Patient deleted');
    } on AppDatabaseException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack('Could not delete patient.');
    }
  }

  void _openSession(PatientSummary patient, PatientSession session) {
    final appState = AppStateScope.of(context);
    if (session.status == SessionStatus.finalized) {
      final linked = _reports
          .where((r) => r.sessionId == session.id)
          .firstOrNull;
      appState.openReports(patientId: patient.id, reportId: linked?.id);
      return;
    }
    appState.openAiAnalysis(patientId: patient.id, resumeSessionId: session.id);
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _compareSessions(
    PatientSession first,
    PatientSession second,
  ) async {
    final appState = AppStateScope.of(context);
    final firstFile = appState.fileStore.resolveExistingFile(
      first.originalImagePath,
    );
    final secondFile = appState.fileStore.resolveExistingFile(
      second.originalImagePath,
    );
    if (firstFile == null || secondFile == null) {
      _showSnack('One of the session radiographs is missing from disk.');
      return;
    }
    await showComparisonDialog(
      context,
      first,
      second,
      (a, b) => const LocalSessionComparisonService().compare(
        a,
        b,
        firstFile,
        secondFile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);

    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: ErrorState(message: _error!, onRetry: _load),
      );
    }

    final patient = _patient;
    if (patient == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Patient not found',
          message: 'This patient record may have been deleted.',
          actionLabel: 'Back to Patients',
          onAction: widget.onBack,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailsHeader(
              patient: patient,
              onBack: widget.onBack,
              onEdit: () => _edit(patient),
              onDelete: () => _delete(patient),
              onNewAnalysis: () =>
                  appState.openAiAnalysis(patientId: patient.id),
            ),
            const SizedBox(height: AppConstants.spacingLarge),
            Expanded(
              child: Material(
                color: AppColors.sidebarSurface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  side: const BorderSide(color: AppColors.sidebarDivider),
                ),
                child: DefaultTabController(
                  key: ValueKey('${patient.id}_${widget.initialTabIndex}'),
                  initialIndex: widget.initialTabIndex.clamp(0, 2),
                  length: 3,
                  child: Column(
                    children: [
                      const TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        labelColor: AppColors.navy,
                        indicatorColor: AppColors.brandBlue,
                        dividerColor: AppColors.sidebarDivider,
                        tabs: [
                          Tab(text: 'Sessions'),
                          Tab(text: 'Reports'),
                          Tab(text: 'Details'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            SessionsTab(
                              sessions: _sessions,
                              highlightedSessionId: widget.highlightedSessionId,
                              onOpen: (s) => _openSession(patient, s),
                              onViewReport: (s) => _openSession(patient, s),
                              onCompare: _compareSessions,
                              onStartFirstAnalysis: () => appState
                                  .openAiAnalysis(patientId: patient.id),
                            ),
                            ReportsTab(
                              reports: _reports,
                              onViewReport: (r) => appState.openReports(
                                patientId: patient.id,
                                reportId: r.id,
                              ),
                              onStartFirstAnalysis: () => appState
                                  .openAiAnalysis(patientId: patient.id),
                            ),
                            DetailsTab(patient: patient),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
