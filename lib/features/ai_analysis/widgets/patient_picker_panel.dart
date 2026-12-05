import 'dart:async';

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/state/app_state.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import 'package:odf_ai/features/patient_archive/data/patient.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';
import 'package:odf_ai/features/patient_archive/widgets/add_patient_dialog.dart';
import 'section_card.dart';

/// Step 1 of AI Analysis: search, pick recent patients, resume drafts, or add a patient.
class PatientPickerPanel extends StatefulWidget {
  const PatientPickerPanel({
    super.key,
    required this.selectedPatientId,
    required this.onSelect,
    required this.onResumeDraft,
  });

  final String? selectedPatientId;
  final ValueChanged<PatientSummary> onSelect;
  final ValueChanged<PatientSession> onResumeDraft;

  @override
  State<PatientPickerPanel> createState() => _PatientPickerPanelState();
}

class _PatientPickerPanelState extends State<PatientPickerPanel> {
  final _searchController = TextEditingController();
  String _query = '';
  List<PatientSummary> _patients = const [];
  List<PatientSession> _drafts = const [];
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
      _load(_query);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _load(value));
  }

  Future<void> _load(String query) async {
    final seq = ++_searchSeq;
    final appState = AppStateScope.of(context);
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final trimmed = query.trim();
      final patientsFuture = trimmed.isEmpty
          ? appState.patients.recent(limit: 5)
          : appState.patients.search(query: trimmed);
      final draftsFuture = appState.sessions.drafts();
      final results = await Future.wait([patientsFuture, draftsFuture]);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _patients = results[0] as List<PatientSummary>;
        _drafts = results[1] as List<PatientSession>;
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

  Future<void> _handleAddPatient() async {
    final appState = AppStateScope.of(context);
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
      final summary = await appState.patients.getById(created.id);
      if (!mounted) return;
      widget.onSelect(
        summary ??
            PatientSummary(
              id: created.id,
              fullName: created.fullName,
              familyName: created.familyName,
              address: created.address,
              gender: created.gender,
              birthDate: created.birthDate,
              createdAt: created.createdAt,
              updatedAt: created.updatedAt,
            ),
      );
    } on AppDatabaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the patient.')),
      );
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _onQueryChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppConstants.spacingMedium,
            runSpacing: AppConstants.spacingSmall,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select a patient',
                    style: AppTextStyles.sectionTitle.copyWith(
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose which patient this cephalometric radiograph belongs to.',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.navyMuted,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: _handleAddPatient,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add patient'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandBlue,
                  foregroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.cardRadius,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMedium),
          TextField(
            controller: _searchController,
            onChanged: _onQueryChanged,
            decoration: InputDecoration(
              hintText: 'Search by patient name or ID',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: _clearSearch,
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                borderSide: const BorderSide(color: AppColors.sidebarDivider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                borderSide: const BorderSide(color: AppColors.brandBlue),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingMedium),
          _buildBody(),
          if (_drafts.isNotEmpty && !_loading && _error == null) ...[
            const Divider(
              height: AppConstants.spacingLarge,
              color: AppColors.sidebarDivider,
            ),
            Text(
              'Continue draft',
              style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
            ),
            const SizedBox(height: AppConstants.spacingSmall),
            for (final draft in _drafts.take(3))
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                ),
                hoverColor: AppColors.sidebarHover,
                leading: const Icon(Icons.history, color: AppColors.brandBlue),
                title: Text(
                  draft.displayImageName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(color: AppColors.navy),
                ),
                subtitle: Text(
                  '${draft.sessionDate} · Draft',
                  style: AppTextStyles.caption,
                ),
                trailing: const Text('Resume'),
                onTap: () => widget.onResumeDraft(draft),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(AppConstants.spacingExtraLarge),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return ErrorState(message: _error!, onRetry: () => _load(_query));
    }

    if (_patients.isEmpty) {
      if (_query.trim().isNotEmpty) {
        return EmptyState(
          icon: Icons.search_off_outlined,
          title: "No results for '${_query.trim()}'",
          message: 'Try another patient name or ID, or add a new patient.',
          actionLabel: 'Clear search',
          onAction: _clearSearch,
        );
      }
      return EmptyState(
        icon: Icons.folder_outlined,
        title: 'No patients yet',
        message:
            'Add a patient record before uploading a cephalometric radiograph.',
        actionLabel: 'Add patient',
        actionIcon: Icons.add,
        onAction: _handleAddPatient,
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _patients.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: AppColors.sidebarDivider),
        itemBuilder: (context, index) {
          final patient = _patients[index];
          final isSelected = patient.id == widget.selectedPatientId;
          final lastText = patient.lastSessionDate == null
              ? 'No finalized analysis'
              : 'Last analysis: ${Patient.isoDay(patient.lastSessionDate!)}';

          return ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            ),
            selected: isSelected,
            selectedTileColor: AppColors.sidebarActive,
            hoverColor: AppColors.sidebarHover,
            onTap: () => widget.onSelect(patient),
            leading: CircleAvatar(
              backgroundColor: AppColors.sidebarActive,
              foregroundColor: AppColors.navy,
              child: Text(patient.initials),
            ),
            title: Text(
              patient.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
            ),
            subtitle: Text(
              'ID: ${patient.shortId} · $lastText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(
              Icons.arrow_forward,
              size: 18,
              color: AppColors.navy,
            ),
          );
        },
      ),
    );
  }
}
