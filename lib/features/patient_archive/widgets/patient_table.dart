import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import '../data/patient.dart';
import 'patient_row.dart';

class PatientTable extends StatelessWidget {
  const PatientTable({
    super.key,
    required this.patients,
    this.query = '',
    this.onOpen,
    this.onClearSearch,
    this.onAddPatient,
  });

  final List<PatientSummary> patients;
  final String query;
  final ValueChanged<PatientSummary>? onOpen;
  final VoidCallback? onClearSearch;
  final VoidCallback? onAddPatient;

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();
    final emptyState = trimmed.isNotEmpty
        ? EmptyState(
            icon: Icons.search_off_outlined,
            title: "No results for '$trimmed'",
            message: 'Try a different patient name or ID, or clear the search filter.',
            actionLabel: 'Clear search',
            onAction: onClearSearch,
          )
        : EmptyState(
            icon: Icons.folder_outlined,
            title: 'No patients yet',
            message: 'Add a patient to track lateral cephalometric sessions and reports.',
            actionLabel: 'Add Patient',
            actionIcon: Icons.add,
            onAction: onAddPatient,
          );

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth < 760 ? 760.0 : box.maxWidth;
        final table = SizedBox(
          width: width,
          height: box.maxHeight < 160 ? 160.0 : box.maxHeight,
          child: Column(
            children: [
              const PatientRow(header: true, cells: [
                Text('Patient Name'),
                Text('Patient ID'),
                Text('Last Analysis'),
                Text('Sessions'),
                Text('Actions'),
              ]),
              Expanded(
                child: patients.isEmpty
                    ? emptyState
                    : ListView.builder(
                        itemCount: patients.length,
                        itemBuilder: (_, i) => _row(patients[i]),
                      ),
              ),
            ],
          ),
        );

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: box.maxHeight < 160 ? SingleChildScrollView(child: table) : table,
        );
      },
    );
  }

  Widget _row(PatientSummary p) {
    final open = onOpen == null ? null : () => onOpen!(p);
    return PatientRow(
      onTap: open,
      cells: [
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.sidebarActive,
              foregroundColor: AppColors.navy,
              child: Text(p.initials),
            ),
            const SizedBox(width: AppConstants.spacingMedium),
            Expanded(
              child: Text(
                p.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        Text(p.shortId),
        Text(p.lastSessionDate == null ? '—' : Patient.isoDay(p.lastSessionDate!)),
        Text('${p.sessionCount}'),
        IconButton(
          onPressed: open,
          tooltip: open != null ? 'Open record' : 'Cannot open record',
          icon: const Icon(Icons.arrow_forward),
        ),
      ],
    );
  }
}
