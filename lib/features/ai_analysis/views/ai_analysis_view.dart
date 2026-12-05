import 'dart:async';

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/state/app_state.dart';
import 'package:odf_ai/core/widgets/confirm_dialog.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import 'package:odf_ai/features/patient_archive/data/patient.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import '../data/analysis_data.dart';
import '../data/analysis_config.dart';
import '../data/analysis_step.dart';
import '../data/angle_calculator.dart';
import '../data/cephalometry_service.dart';
import '../data/dart_rag_agent.dart';
import '../data/geometry.dart';
import '../data/image_selection.dart';
import '../widgets/analysis_header.dart';
import '../widgets/analysis_layout.dart';
import '../widgets/analysis_measurements_step.dart';
import '../widgets/analysis_step_actions.dart';
import '../widgets/analysis_stepper.dart';
import '../widgets/analysis_upload_view.dart';
import '../widgets/patient_picker_panel.dart';
import '../widgets/radiograph_card.dart';
import '../widgets/report_card.dart';
import '../widgets/selected_patient_chip.dart';

class AiAnalysisView extends StatefulWidget {
  const AiAnalysisView({super.key});

  @override
  State<AiAnalysisView> createState() => _AiAnalysisViewState();
}

class _AiAnalysisViewState extends State<AiAnalysisView> {
  AnalysisStep _step = AnalysisStep.patient;
  PatientSummary? _patient;
  PatientSession? _activeSession;
  PickedImage? _image;
  bool _imageFileMissing = false;
  bool _loadingLaunch = false;
  String? _launchError;

  String? _uploadError;
  String? _reportError;
  bool _isChoosing = false;
  bool _isDetecting = false;
  bool _detectionCompleted = false;
  String? _detectionError;
  List<Measurement> _measurements = const [];
  List<String> _findings = const [];
  String? _modelRevision;
  String? _ragSummary;
  bool _isSavingReport = false;

  List<Offset> _landmarks = [];
  List<Offset> _initialLandmarks = [];
  final List<List<Offset>> _undoStack = [];
  final List<List<Offset>> _redoStack = [];
  int? _selectedLandmarkIndex;

  double? _mmPerPixel;
  bool _calibrationError = false;
  int _lastLaunchSeq = -1;
  int _loadSeq = 0;

  Timer? _landmarkDebounce;
  bool _pendingLandmarkSave = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    if (_lastLaunchSeq != appState.analysisLaunchSeq) {
      _lastLaunchSeq = appState.analysisLaunchSeq;
      _initFromLaunch(appState);
    }
  }

  @override
  void dispose() {
    _landmarkDebounce?.cancel();
    super.dispose();
  }

  Future<void> _initFromLaunch(AppState appState) async {
    final seq = ++_loadSeq;
    _landmarkDebounce?.cancel();
    _pendingLandmarkSave = false;
    appState.setUnsavedAnalysis(false);

    final resumeId = appState.resumeSessionId;
    final patientId = appState.selectedPatientId;
    appState.clearResumeSession();

    setState(() {
      _patient = null;
      _activeSession = null;
      _image = null;
      _imageFileMissing = false;
      _uploadError = null;
      _reportError = null;
      _isDetecting = false;
      _detectionCompleted = false;
      _isDetecting = false;
      _measurements = const [];
      _findings = const [];
      _modelRevision = null;
      _ragSummary = null;
      _detectionError = null;
      _measurements = const [];
      _findings = const [];
      _modelRevision = null;
      _landmarks = [];
      _initialLandmarks = [];
      _undoStack.clear();
      _redoStack.clear();
      _selectedLandmarkIndex = null;
      _mmPerPixel = null;
      _calibrationError = false;
      _launchError = null;
      _loadingLaunch = resumeId != null || patientId != null;
      _step = patientId != null || resumeId != null
          ? AnalysisStep.upload
          : AnalysisStep.patient;
    });

    if (resumeId != null) {
      await _resumeDraftById(appState, resumeId, seq);
      return;
    }

    if (patientId != null) {
      try {
        final summary = await appState.patients.getById(patientId);
        if (!mounted || seq != _loadSeq) return;
        setState(() {
          _patient = summary;
          _step = summary != null ? AnalysisStep.upload : AnalysisStep.patient;
          _loadingLaunch = false;
        });
      } on AppDatabaseException catch (e) {
        if (!mounted || seq != _loadSeq) return;
        setState(() {
          _launchError = e.message;
          _loadingLaunch = false;
        });
      }
    }
  }

  Future<void> _resumeDraftById(
    AppState appState,
    String sessionId,
    int seq,
  ) async {
    try {
      final session = await appState.sessions.getById(sessionId);
      if (!mounted || seq != _loadSeq) return;
      if (session == null) {
        setState(() {
          _launchError = 'Draft session could not be found.';
          _loadingLaunch = false;
        });
        return;
      }

      final patient = await appState.patients.getById(session.patientId);
      if (!mounted || seq != _loadSeq) return;

      appState.setSelectedPatientId(session.patientId);
      final file = appState.fileStore.resolveExistingFile(
        session.originalImagePath,
      );
      final restoredImage = file == null
          ? null
          : PickedImage(
              provider: FileImage(file),
              name: session.displayImageName,
              path: file.path,
              sizeBytes: file.lengthSync(),
              widthPx: session.widthPx,
              heightPx: session.heightPx,
              isDemo: false,
            );

      final points = [
        for (final p in session.landmarks.values) Offset(p.x, p.y),
      ];

      setState(() {
        _patient = patient;
        _activeSession = session;
        _image = restoredImage;
        _imageFileMissing = file == null;
        _landmarks = points;
        _mmPerPixel = session.mmPerPixel;
        _detectionCompleted = session.landmarksSource != LandmarksSource.none;
        _step = restoredImage != null
            ? AnalysisStep.reviewLandmarks
            : AnalysisStep.upload;
        _loadingLaunch = false;
      });
      if (restoredImage != null && !_detectionCompleted) _runDetection();
    } on AppDatabaseException catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _launchError = e.message;
        _loadingLaunch = false;
      });
    }
  }

  Future<void> _pickImage(Future<ImagePickResult> Function() picker) async {
    if (_isChoosing) return;
    final appState = AppStateScope.of(context);
    final patient = _patient;
    if (patient == null) return;

    setState(() {
      _isChoosing = true;
      _uploadError = null;
      _reportError = null;
    });

    final result = await picker();
    if (!mounted) return;
    setState(() => _isChoosing = false);

    if (result.cancelled) return;
    if (result.errorMessage != null) {
      setState(() => _uploadError = result.errorMessage);
      return;
    }

    final picked = result.image;
    if (picked == null) return;

    try {
      if (_activeSession != null) {
        await appState.sessions.replaceImage(
          sessionId: _activeSession!.id,
          newSourceImagePath: picked.path,
          widthPx: picked.widthPx,
          heightPx: picked.heightPx,
        );
        final refreshed = await appState.sessions.getById(_activeSession!.id);
        if (!mounted) return;
        setState(() {
          _activeSession = refreshed;
          _image = picked;
          _imageFileMissing = false;
          _uploadError = null;
          _landmarks = [];
          _initialLandmarks = [];
          _undoStack.clear();
          _redoStack.clear();
          _selectedLandmarkIndex = null;
          _detectionCompleted = false;
          _isDetecting = false;
          _measurements = const [];
          _findings = const [];
          _modelRevision = null;
          _detectionError = null;
        });
      } else {
        final created = await appState.sessions.createDraft(
          patientId: patient.id,
          sourceImagePath: picked.path,
          widthPx: picked.widthPx,
          heightPx: picked.heightPx,
        );
        if (!mounted) return;
        setState(() {
          _activeSession = created;
          _image = picked;
          _imageFileMissing = false;
          _uploadError = null;
          _landmarks = [];
          _initialLandmarks = [];
          _undoStack.clear();
          _redoStack.clear();
          _selectedLandmarkIndex = null;
          _detectionCompleted = false;
          _isDetecting = false;
          _measurements = const [];
          _findings = const [];
          _modelRevision = null;
          _detectionError = null;
        });
      }
      appState.notifyDataChanged();
    } on AppDatabaseException catch (e) {
      if (!mounted) return;
      setState(() => _uploadError = e.message);
    }
  }

  Future<void> _removeImage() async {
    final appState = AppStateScope.of(context);
    final session = _activeSession;

    if (session != null) {
      final confirmed = await ConfirmDialog.show(
        context,
        title: 'Remove radiograph?',
        message:
            'This will delete the draft session and its saved radiograph file.',
        confirmLabel: 'Remove',
        cancelLabel: 'Keep',
      );
      if (!confirmed || !mounted) return;
      try {
        await appState.sessions.delete(session.id);
        appState.notifyDataChanged();
      } on AppDatabaseException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
    }

    if (!mounted) return;
    _landmarkDebounce?.cancel();
    _pendingLandmarkSave = false;
    appState.setUnsavedAnalysis(false);
    setState(() {
      _activeSession = null;
      _image = null;
      _imageFileMissing = false;
      _uploadError = null;
      _reportError = null;
      _landmarks = [];
      _initialLandmarks = [];
      _undoStack.clear();
      _redoStack.clear();
      _selectedLandmarkIndex = null;
      _detectionCompleted = false;
      _isDetecting = false;
      _measurements = const [];
      _findings = const [];
      _modelRevision = null;
      _detectionError = null;
    });
  }

  Future<void> _changePatient() async {
    final appState = AppStateScope.of(context);
    if (_pendingLandmarkSave) {
      final leave = await ConfirmDialog.show(
        context,
        title: 'Unsaved landmark edits',
        message: 'Changes are still saving. Switch patient anyway?',
        confirmLabel: 'Switch patient',
      );
      if (!leave || !mounted) return;
    }

    _landmarkDebounce?.cancel();
    _pendingLandmarkSave = false;
    appState.setUnsavedAnalysis(false);
    appState.setSelectedPatientId(null);
    setState(() {
      _patient = null;
      _activeSession = null;
      _image = null;
      _imageFileMissing = false;
      _uploadError = null;
      _reportError = null;
      _landmarks = [];
      _initialLandmarks = [];
      _undoStack.clear();
      _redoStack.clear();
      _selectedLandmarkIndex = null;
      _detectionCompleted = false;
      _isDetecting = false;
      _measurements = const [];
      _findings = const [];
      _modelRevision = null;
      _detectionError = null;
      _mmPerPixel = null;
      _calibrationError = false;
      _step = AnalysisStep.patient;
    });
  }

  Future<void> _runDetection() async {
    final image = _image;
    if (image == null) return;
    setState(() {
      _isDetecting = true;
      _detectionError = null;
    });

    try {
      final result = await const CephalometryService().analyze(
        imagePath: image.path,
        widthPx: image.widthPx,
        heightPx: image.heightPx,
        mmPerPixel: _mmPerPixel,
      );
      if (!mounted || !identical(image, _image)) return;
      setState(() {
        _isDetecting = false;
        _detectionCompleted = true;
        _initialLandmarks = List<Offset>.from(result.landmarks);
        _landmarks = List<Offset>.from(result.landmarks);
        _measurements = result.measurements;
        _findings = [
          ...result.findings,
          if (result.calibrationWarning != null) result.calibrationWarning!,
        ];
        _modelRevision = result.modelRevision;
        _ragSummary = result.ragSummary;
        _undoStack.clear();
        _redoStack.clear();
        _selectedLandmarkIndex = _landmarks.isNotEmpty ? 0 : null;
      });
      if (_activeSession != null) {
        final appState = AppStateScope.of(context);
        await appState.sessions.saveLandmarks(
          sessionId: _activeSession!.id,
          landmarks: {
            for (var i = 0; i < _landmarks.length; i++)
              'L${i + 1}': Offset01(x: _landmarks[i].dx, y: _landmarks[i].dy),
          },
          source: LandmarksSource.ai.dbValue,
        );
        final records = <MeasurementRecord>[];
        for (final item in _measurements) {
          final record = item.toMeasurementRecord(
            _activeSession!.id,
            _mmPerPixel,
          );
          if (record != null) records.add(record);
        }
        await appState.sessions.replaceMeasurements(
          _activeSession!.id,
          records,
        );
        await appState.sessions.replaceFindings(_activeSession!.id, _findings);
        appState.notifyDataChanged();
      }
    } on CephalometryException catch (e) {
      if (!mounted || !identical(image, _image)) return;
      setState(() {
        _isDetecting = false;
        _detectionError = e.message;
      });
    } catch (e) {
      if (!mounted || !identical(image, _image)) return;
      setState(() {
        _isDetecting = false;
        _detectionError = 'AI analysis failed: $e';
      });
    }
  }

  void _scheduleLandmarkSave() {
    final session = _activeSession;
    if (session == null) return;

    final appState = AppStateScope.of(context);
    _pendingLandmarkSave = true;
    appState.setUnsavedAnalysis(true);

    _landmarkDebounce?.cancel();
    _landmarkDebounce = Timer(
      const Duration(milliseconds: 500),
      _flushLandmarks,
    );
  }

  Future<void> _flushLandmarks() async {
    final session = _activeSession;
    if (session == null || !_pendingLandmarkSave) return;
    final appState = AppStateScope.of(context);

    final map = <String, Offset01>{
      for (var i = 0; i < _landmarks.length; i++)
        'L${i + 1}': Offset01(x: _landmarks[i].dx, y: _landmarks[i].dy),
    };
    final source = _initialLandmarks.isNotEmpty
        ? LandmarksSource.aiCorrected.dbValue
        : LandmarksSource.manual.dbValue;

    try {
      await appState.sessions.saveLandmarks(
        sessionId: session.id,
        landmarks: map,
        source: _landmarks.isEmpty ? LandmarksSource.none.dbValue : source,
      );
      final records = <MeasurementRecord>[];
      for (final item in _measurements) {
        final record = item.toMeasurementRecord(session.id, _mmPerPixel);
        if (record != null) records.add(record);
      }
      await appState.sessions.replaceMeasurements(session.id, records);
      await appState.sessions.replaceFindings(session.id, _findings);
      if (!mounted) return;
      _pendingLandmarkSave = false;
      appState.setUnsavedAnalysis(false);
    } catch (_) {
      // Keep pending flag so user is warned before leaving if autosave failed.
    }
  }

  void _nudgeSelected(Offset delta) {
    final index = _selectedLandmarkIndex;
    if (index == null || index < 0 || index >= _landmarks.length) return;
    final current = _landmarks[index];
    final nextPoint = Offset(
      (current.dx + delta.dx).clamp(0.0, 1.0),
      (current.dy + delta.dy).clamp(0.0, 1.0),
    );
    if (nextPoint == current) return;

    final nextLandmarks = List<Offset>.from(_landmarks)..[index] = nextPoint;
    final refreshed = _revalidateAngles(nextLandmarks);
    setState(() {
      _undoStack.add(List<Offset>.from(_landmarks));
      _redoStack.clear();
      _landmarks = nextLandmarks;
      _measurements = refreshed.measurements;
      _findings = refreshed.findings;
      _ragSummary = refreshed.summary;
    });
    _scheduleLandmarkSave();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    final nextLandmarks = _undoStack.last;
    final refreshed = _revalidateAngles(nextLandmarks);
    setState(() {
      _redoStack.add(List<Offset>.from(_landmarks));
      _landmarks = _undoStack.removeLast();
      _measurements = refreshed.measurements;
      _findings = refreshed.findings;
      _ragSummary = refreshed.summary;
    });
    _scheduleLandmarkSave();
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    final nextLandmarks = _redoStack.last;
    final refreshed = _revalidateAngles(nextLandmarks);
    setState(() {
      _undoStack.add(List<Offset>.from(_landmarks));
      _landmarks = _redoStack.removeLast();
      _measurements = refreshed.measurements;
      _findings = refreshed.findings;
      _ragSummary = refreshed.summary;
    });
    _scheduleLandmarkSave();
  }

  void _resetToAi() {
    if (_initialLandmarks.isEmpty) return;
    final nextLandmarks = List<Offset>.from(_initialLandmarks);
    final refreshed = _revalidateAngles(nextLandmarks);
    setState(() {
      _undoStack.add(List<Offset>.from(_landmarks));
      _redoStack.clear();
      _landmarks = nextLandmarks;
      _measurements = refreshed.measurements;
      _findings = refreshed.findings;
      _ragSummary = refreshed.summary;
    });
    _scheduleLandmarkSave();
  }

  ({List<Measurement> measurements, List<String> findings, String summary})
  _revalidateAngles(List<Offset> normalized) {
    final image = _image;
    if (image == null || normalized.length != kLandmarkCount) {
      return (
        measurements: _measurements,
        findings: _findings,
        summary: _ragSummary ?? '',
      );
    }
    final points = [
      for (final point in normalized)
        Point2(point.dx * image.widthPx, point.dy * image.heightPx),
    ];
    final result = AngleCalculator.compute(points);
    final measurements = <Measurement>[];
    for (final code in kAngleOrder) {
      final value = result.angles[code];
      final warning = result.warnings
          .where((item) => item.angle == code)
          .firstOrNull;
      if (value == null) {
        measurements.add(
          Measurement(
            icon: Icons.warning_amber_outlined,
            code: code,
            label: '$code Angle',
            value: 'Unavailable',
            unit: 'deg',
            detail:
                warning?.reason ??
                'Required landmark geometry was not available.',
          ),
        );
        continue;
      }
      final range = kNormalRanges[code];
      measurements.add(
        Measurement(
          icon: Icons.architecture,
          code: code,
          label: '$code Angle',
          value: '${value.toStringAsFixed(1)} deg',
          unit: 'deg',
          detail: [
            if (range != null)
              'Reference: ${range[0].toInt()}–${range[1].toInt()} deg',
            kAngleFormulas[code],
          ].whereType<String>().join(' · '),
        ),
      );
    }
    final summary = const DartRagAgent().summarize({
      'angles': result.angles,
      'normal_ranges': kNormalRanges,
      'warnings': result.warnings.map((item) => item.toJson()).toList(),
      'calibration': <String, dynamic>{'warning': null},
    });
    return (
      measurements: measurements,
      findings: result.warnings
          .map((item) => item.toString())
          .toList(growable: false),
      summary: summary,
    );
  }

  Future<void> _onCalibrationChanged(double? value, bool hasError) async {
    setState(() {
      _mmPerPixel = value;
      _calibrationError = hasError;
    });
    if (hasError) return;

    final session = _activeSession;
    if (session == null) return;
    final appState = AppStateScope.of(context);
    try {
      await appState.sessions.setCalibration(
        sessionId: session.id,
        mmPerPixel: value,
      );
      final refreshed = await appState.sessions.getById(session.id);
      if (refreshed != null && refreshed.measurements.isNotEmpty) {
        await appState.sessions.replaceMeasurements(
          session.id,
          refreshed.measurements,
        );
      }
      appState.notifyDataChanged();
    } on AppDatabaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _goToStep(AnalysisStep nextStep) {
    setState(() {
      _step = nextStep;
      _reportError = null;
    });
    if (nextStep == AnalysisStep.reviewLandmarks &&
        _image != null &&
        !_detectionCompleted &&
        !_isDetecting) {
      _runDetection();
    }
  }

  Future<void> _saveReport() async {
    final image = _image;
    final patient = _patient;
    if (image == null || patient == null) return;

    final session = _activeSession;
    if (session == null) return;
    if (_isSavingReport) return;
    final appState = AppStateScope.of(context);
    setState(() => _isSavingReport = true);

    try {
      if (_pendingLandmarkSave) {
        _landmarkDebounce?.cancel();
        await _flushLandmarks();
      }
      final reportSummary =
          _ragSummary ??
          'Cephalometric analysis completed for ${image.widthPx} x ${image.heightPx} px. '
              'The angle table contains all configured angles; unavailable geometry is recorded for review.';
      final report = await appState.sessions.finalize(
        sessionId: session.id,
        title: 'Orthodontic Analysis Report',
        summary: reportSummary,
      );
      if (!mounted) return;
      appState.setUnsavedAnalysis(false);
      appState.notifyDataChanged();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Report saved')));
      appState.openReports(patientId: patient.id, reportId: report.id);
    } on AppDatabaseException catch (e) {
      if (!mounted) return;
      setState(() => _reportError = e.message);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isSavingReport = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);

    if (_loadingLaunch) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_launchError != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: ErrorState(
          message: _launchError!,
          onRetry: () => _initFromLaunch(appState),
        ),
      );
    }

    final patient = _patient;
    final image = _image;
    final isDemo = image?.isDemo ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnalysisHeader(isDraft: _activeSession != null),
              const SizedBox(height: AppConstants.spacingMedium),
              AnalysisStepper(currentStep: _step, onStepSelected: _goToStep),
              if (patient != null) ...[
                const SizedBox(height: AppConstants.spacingMedium),
                SelectedPatientChip(
                  patient: patient,
                  onChangePatient: _changePatient,
                ),
              ],
              const SizedBox(height: AppConstants.spacingLarge),
              _buildStepBody(appState, patient, image, isDemo),
              const SizedBox(height: AppConstants.spacingLarge),
              _buildActions(patient, image),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(
    AppState appState,
    PatientSummary? patient,
    PickedImage? image,
    bool isDemo,
  ) {
    switch (_step) {
      case AnalysisStep.patient:
        return PatientPickerPanel(
          selectedPatientId: appState.selectedPatientId,
          onSelect: (selected) {
            appState.setSelectedPatientId(selected.id);
            setState(() {
              _patient = selected;
              _step = AnalysisStep.upload;
            });
          },
          onResumeDraft: (draft) {
            appState.openAiAnalysis(
              patientId: draft.patientId,
              resumeSessionId: draft.id,
            );
          },
        );
      case AnalysisStep.upload:
        return AnalysisUploadView(
          image: image,
          imageMissing: _imageFileMissing,
          errorMessage: _uploadError,
          isChoosing: _isChoosing,
          onChooseImage: () => _pickImage(pickImage),
          onRemoveImage: image != null || _imageFileMissing
              ? _removeImage
              : null,
        );
      case AnalysisStep.reviewLandmarks:
        if (image == null) {
          return AnalysisUploadView(
            image: null,
            imageMissing: _imageFileMissing,
            errorMessage: _uploadError,
            isChoosing: _isChoosing,
            onChooseImage: () => _pickImage(pickImage),
            onRemoveImage: _imageFileMissing ? _removeImage : null,
          );
        }
        return _buildRadiograph(image, isDemo);
      case AnalysisStep.measurements:
        return AnalysisMeasurementsStep(
          isDemo: isDemo,
          measurements: _measurements,
          mmPerPixel: _mmPerPixel,
          onCalibrationChanged: _onCalibrationChanged,
        );
      case AnalysisStep.report:
        if (image == null) return const SizedBox.shrink();
        final summary = isDemo
            ? AnalysisData.sample.summary
            : _ragSummary ??
                  'AI analysis completed for ${image.widthPx} × ${image.heightPx} px. Model revision: ${_modelRevision ?? 'unknown'}.';
        final measurements = _measurements;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_reportError != null) ...[
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingMedium),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  border: Border.all(color: AppColors.error),
                ),
                child: Text(
                  _reportError!,
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
              ),
              const SizedBox(height: AppConstants.spacingMedium),
            ],
            AnalysisLayout(
              radiograph: _buildRadiograph(image, isDemo),
              report: ReportCard(
                summary: summary,
                measurements: measurements,
                mmPerPixel: _mmPerPixel,
                isDemo: isDemo,
                onSaveReport: _isSavingReport ? null : _saveReport,
              ),
            ),
          ],
        );
    }
  }

  Widget _buildRadiograph(PickedImage image, bool isDemo) {
    final canReset =
        _initialLandmarks.isNotEmpty &&
        !_listsEqual(_landmarks, _initialLandmarks);
    return RadiographCard(
      imageProvider: image.provider,
      landmarks: _landmarks,
      isDemo: isDemo,
      isAnalyzing: _isDetecting,
      detectionError: _detectionError,
      onRetryDetection: _runDetection,
      selectedLandmarkIndex: _selectedLandmarkIndex,
      onSelectLandmark: (index) =>
          setState(() => _selectedLandmarkIndex = index),
      onNudgeSelected: _nudgeSelected,
      onUndo: _undo,
      onRedo: _redo,
      onResetToAi: _resetToAi,
      canUndo: _undoStack.isNotEmpty,
      canRedo: _redoStack.isNotEmpty,
      canResetToAi: canReset,
    );
  }

  Widget _buildActions(PatientSummary? patient, PickedImage? image) {
    switch (_step) {
      case AnalysisStep.patient:
        return AnalysisStepActions(
          showBack: false,
          onBack: null,
          backTooltip: 'Already at the first step',
          onNext: patient != null ? () => _goToStep(AnalysisStep.upload) : null,
          nextLabel: 'Next',
          nextTooltip: patient != null
              ? 'Continue to radiograph upload'
              : 'Select a patient to continue',
        );
      case AnalysisStep.upload:
        return AnalysisStepActions(
          onBack: () => _goToStep(AnalysisStep.patient),
          backTooltip: 'Return to patient selection',
          onNext: image != null
              ? () => _goToStep(AnalysisStep.reviewLandmarks)
              : null,
          nextLabel: 'Next',
          nextTooltip: image != null
              ? 'Review radiograph and landmarks'
              : 'Choose a valid JPG or PNG radiograph first',
        );
      case AnalysisStep.reviewLandmarks:
        final ready =
            !_isDetecting &&
            _detectionCompleted &&
            _detectionError == null &&
            image != null;
        return AnalysisStepActions(
          onBack: () => _goToStep(AnalysisStep.upload),
          backTooltip: 'Return to radiograph upload',
          onNext: ready ? () => _goToStep(AnalysisStep.measurements) : null,
          nextLabel: 'Next',
          nextTooltip: ready
              ? 'Continue to measurements and calibration'
              : 'Wait for detection or upload an image first',
        );
      case AnalysisStep.measurements:
        return AnalysisStepActions(
          onBack: () => _goToStep(AnalysisStep.reviewLandmarks),
          backTooltip: 'Return to landmark review',
          onNext: !_calibrationError
              ? () => _goToStep(AnalysisStep.report)
              : null,
          nextLabel: 'Next',
          nextTooltip: _calibrationError
              ? 'Enter a valid mm/pixel value greater than 0 or clear the field'
              : 'Continue to final report',
        );
      case AnalysisStep.report:
        return AnalysisStepActions(
          onBack: () => _goToStep(AnalysisStep.measurements),
          backTooltip: 'Return to measurements',
          onNext: _isSavingReport ? null : _saveReport,
          nextLabel: 'Save report',
          nextIcon: Icons.save_outlined,
          nextTooltip: 'Finalize session and open in Reports',
        );
    }
  }

  static bool _listsEqual(List<Offset> a, List<Offset> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
