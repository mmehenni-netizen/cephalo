import 'dart:async';

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/state/app_state.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import '../data/patient.dart';
import '../widgets/add_patient_dialog.dart';
import '../widgets/directory_toolbar.dart';
import '../widgets/patient_table.dart';
import '../widgets/patients_header.dart';
import 'patient_details_view.dart';

class PatientsView extends StatefulWidget {
  const PatientsView({super.key});

  @override
  State<PatientsView> createState() => _PatientsViewState();
}

class _PatientsViewState extends State<PatientsView> {
  String _query = '';
  List<PatientSummary> _patients = const [];
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  int _searchSeq = 0;
  int _lastRevision = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = AppStateScope.of(context);
    if (_lastRevision != appState.dataRevision) {
      _lastRevision = appState.dataRevision;
      _runSearch(_query);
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
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => _runSearch(value),
    );
  }

  Future<void> _runSearch(String query) async {
    final seq = ++_searchSeq;
    final appState = AppStateScope.of(context);
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final results = await appState.patients.search(query: query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _patients = results;
        _loading = false;
      });
    } on AppDatabaseException catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _error = 'Could not load patients.';
        _loading = false;
      });
    }
  }

  Future<void> _add(AppState appState) async {
    final input = await showDialog<PatientFormInput>(
      context: context,
      builder: (_) => const AddPatientDialog(),
    );
    if (input == null || !mounted) return;

    try {
      final created = await appState.patients.create(
        fullName: input.fullName,
        familyName: input.familyName,
        address: input.address,
        gender: input.gender,
        birthDate: input.birthDate,
      );
      if (!mounted) return;
      appState.notifyDataChanged();
      appState.openPatientDetails(created.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Patient added'),
          action: SnackBarAction(
            label: 'Start analysis',
            onPressed: () => appState.openAiAnalysis(patientId: created.id),
          ),
        ),
      );
    } on AppDatabaseException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Could not save the patient.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final selectedDetailsId = appState.selectedDetailsPatientId;
    if (selectedDetailsId != null) {
      return PatientDetailsView(
        patientId: selectedDetailsId,
        initialTabIndex: appState.detailsTabIndex,
        highlightedSessionId: appState.highlightedSessionId,
        onBack: appState.closePatientDetails,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PatientsHeader(onAdd: () => _add(appState)),
            const SizedBox(height: AppConstants.spacingLarge),
            Expanded(
              child: Material(
                color: AppColors.sidebarSurface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  side: const BorderSide(color: AppColors.sidebarDivider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DirectoryToolbar(
                      count: _patients.length,
                      query: _query,
                      onSearch: _onSearchChanged,
                    ),
                    Expanded(
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _error != null
                          ? ErrorState(
                              message: _error!,
                              onRetry: () => _runSearch(_query),
                            )
                          : PatientTable(
                              patients: _patients,
                              query: _query,
                              onClearSearch: () => _onSearchChanged(''),
                              onAddPatient: () => _add(appState),
                              onOpen: (p) => appState.openPatientDetails(p.id),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
