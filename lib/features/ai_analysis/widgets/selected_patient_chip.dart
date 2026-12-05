import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/features/patient_archive/data/patient.dart';

/// Displays the currently selected patient across the AI Analysis workflow.
class SelectedPatientChip extends StatelessWidget {
  const SelectedPatientChip({
    super.key,
    required this.patient,
    required this.onChangePatient,
    this.changeTooltip = 'Choose a different patient',
  });

  final PatientSummary patient;
  final VoidCallback? onChangePatient;
  final String changeTooltip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMedium,
        vertical: AppConstants.spacingSmall,
      ),
      decoration: BoxDecoration(
        color: AppColors.sidebarSurface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: AppColors.sidebarDivider),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppConstants.spacingMedium,
        runSpacing: AppConstants.spacingSmall,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.sidebarActive,
                foregroundColor: AppColors.navy,
                child: Text(
                  patient.initials,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSmall),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                    ),
                    Text(
                      'Patient ID: ${patient.shortId}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Tooltip(
            message: changeTooltip,
            child: OutlinedButton.icon(
              onPressed: onChangePatient,
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: const Text('Change'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.sidebarDivider),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
