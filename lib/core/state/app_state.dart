import 'package:flutter/material.dart';
import 'package:odf_ai/core/database/file_store.dart';
import 'package:odf_ai/core/database/settings_repository.dart';
import 'package:odf_ai/core/widgets/app_sidebar.dart';
import 'package:odf_ai/features/ai_analysis/data/session_repository.dart';
import 'package:odf_ai/features/patient_archive/data/patient_repository.dart';
import 'package:odf_ai/features/reports/data/report_repository.dart';

/// Shared application navigation state and SQLite repository container.
class AppState extends ChangeNotifier {
  AppState({
    required this.patients,
    required this.sessions,
    required this.reports,
    required this.settings,
    required this.fileStore,
  });

  final PatientRepository patients;
  final SessionRepository sessions;
  final ReportRepository reports;
  final SettingsRepository settings;
  final FileStore fileStore;

  SidebarDestination _currentDestination = SidebarDestination.aiAnalysis;
  String? _selectedPatientId;
  String? _selectedDetailsPatientId;
  int _detailsTabIndex = 0;
  String? _highlightedSessionId;
  String? _selectedReportId;
  String? _selectedReportPatientId;
  String? _resumeSessionId;
  int _analysisLaunchSeq = 0;
  int _dataRevision = 0;
  bool _hasUnsavedAnalysis = false;

  SidebarDestination get currentDestination => _currentDestination;
  String? get selectedPatientId => _selectedPatientId;
  String? get selectedDetailsPatientId => _selectedDetailsPatientId;
  int get detailsTabIndex => _detailsTabIndex;
  String? get highlightedSessionId => _highlightedSessionId;
  String? get selectedReportId => _selectedReportId;
  String? get selectedReportPatientId => _selectedReportPatientId;
  String? get resumeSessionId => _resumeSessionId;
  int get analysisLaunchSeq => _analysisLaunchSeq;
  int get dataRevision => _dataRevision;
  bool get hasUnsavedAnalysis => _hasUnsavedAnalysis;

  void notifyDataChanged() {
    _dataRevision++;
    notifyListeners();
  }

  void setSelectedPatientId(String? patientId) {
    _selectedPatientId = patientId;
    notifyListeners();
  }

  void setUnsavedAnalysis(bool value) {
    if (_hasUnsavedAnalysis == value) return;
    _hasUnsavedAnalysis = value;
    notifyListeners();
  }

  void setDestination(SidebarDestination destination) {
    if (destination != SidebarDestination.aiAnalysis) {
      _hasUnsavedAnalysis = false;
    }
    _currentDestination = destination;
    notifyListeners();
  }

  void openAiAnalysis({String? patientId, String? resumeSessionId}) {
    _selectedPatientId = patientId;
    _resumeSessionId = resumeSessionId;
    _analysisLaunchSeq++;
    _hasUnsavedAnalysis = false;
    _currentDestination = SidebarDestination.aiAnalysis;
    notifyListeners();
  }

  void clearResumeSession() {
    _resumeSessionId = null;
  }

  void openPatientDetails(
    String patientId, {
    int tabIndex = 0,
    String? highlightSessionId,
  }) {
    _selectedDetailsPatientId = patientId;
    _detailsTabIndex = tabIndex;
    _highlightedSessionId = highlightSessionId;
    _hasUnsavedAnalysis = false;
    _currentDestination = SidebarDestination.patients;
    notifyListeners();
  }

  void closePatientDetails() {
    _selectedDetailsPatientId = null;
    _highlightedSessionId = null;
    notifyListeners();
  }

  void openReports({String? patientId, String? reportId}) {
    _selectedReportPatientId = patientId;
    _selectedReportId = reportId;
    _hasUnsavedAnalysis = false;
    _currentDestination = SidebarDestination.reports;
    notifyListeners();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null && scope.notifier != null, 'AppStateScope not found in widget tree');
    return scope!.notifier!;
  }
}
