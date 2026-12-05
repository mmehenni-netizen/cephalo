import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/patient.dart';

class DetailsHeader extends StatelessWidget {
  const DetailsHeader({
    super.key,
    required this.patient,
    required this.onBack,
    this.onEdit,
    this.onDelete,
    this.onNewAnalysis,
  });

  final PatientSummary patient;
  final VoidCallback onBack;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onNewAnalysis;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
    );
    final genderLabel = patient.gender == 'F' ? 'Female' : 'Male';
    final ageYears = patient.ageYearsAt(DateTime.now());
    final ageSuffix = ageYears == null ? '' : ' · $ageYears yrs';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Patients'),
            style: TextButton.styleFrom(foregroundColor: AppColors.navy),
          ),
        ),
        const SizedBox(height: AppConstants.spacingSmall),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppConstants.spacingMedium,
          runSpacing: AppConstants.spacingMedium,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.sidebarActive,
                  foregroundColor: AppColors.navy,
                  child: Text(
                    patient.initials,
                    style: AppTextStyles.sectionTitle.copyWith(
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.spacingMedium),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.fullName,
                        style: AppTextStyles.pageTitle.copyWith(
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Patient ID: ${patient.shortId} · $genderLabel$ageSuffix',
                        style: AppTextStyles.caption,
                      ),
                      if (patient.familyName.isNotEmpty ||
                          patient.address.isNotEmpty)
                        Text(
                          [
                            if (patient.familyName.isNotEmpty)
                              'Family: ${patient.familyName}',
                            if (patient.address.isNotEmpty) patient.address,
                          ].join(' / '),
                          style: AppTextStyles.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: AppConstants.spacingSmall,
              runSpacing: AppConstants.spacingSmall,
              children: [
                Tooltip(
                  message: onDelete == null
                      ? 'Deleting unavailable'
                      : 'Delete patient and all linked data',
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      shape: shape,
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.sidebarDivider),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingMedium,
                        vertical: AppConstants.spacingMedium,
                      ),
                    ),
                  ),
                ),
                Tooltip(
                  message: onEdit == null
                      ? 'Editing unavailable'
                      : 'Edit patient demographics',
                  child: OutlinedButton(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      shape: shape,
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(color: AppColors.sidebarDivider),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingLarge,
                        vertical: AppConstants.spacingMedium,
                      ),
                    ),
                    child: const Text('Edit Details'),
                  ),
                ),
                Tooltip(
                  message: onNewAnalysis == null
                      ? 'Analysis unavailable'
                      : 'Start a new analysis for ${patient.fullName}',
                  child: FilledButton.icon(
                    onPressed: onNewAnalysis,
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: const Text('New Analysis'),
                    style: FilledButton.styleFrom(
                      shape: shape,
                      backgroundColor: AppColors.brandBlue,
                      foregroundColor: AppColors.surface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingLarge,
                        vertical: AppConstants.spacingMedium,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
