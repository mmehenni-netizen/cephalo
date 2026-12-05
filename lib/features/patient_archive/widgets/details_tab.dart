import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import '../data/patient.dart';

class DetailsTab extends StatelessWidget {
  const DetailsTab({super.key, required this.patient});

  final PatientSummary patient;

  @override
  Widget build(BuildContext context) {
    final rows = {
      'Full name': patient.fullName,
      'Gender': patient.gender == 'F' ? 'Female' : 'Male',
      'Birth date': patient.birthDate == null ? '—' : Patient.isoDay(patient.birthDate!),
      'Created': Patient.isoDay(patient.createdAt.toLocal()),
      'Last updated': Patient.isoDay(patient.updatedAt.toLocal()),
    };
    return ListView(
      padding: const EdgeInsets.all(AppConstants.spacingSmall),
      children: [
        for (final row in rows.entries)
          ListTile(title: Text(row.key), subtitle: Text(row.value)),
      ],
    );
  }
}
