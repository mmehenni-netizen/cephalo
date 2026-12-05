import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';

class AnalysisActions extends StatelessWidget {
  const AnalysisActions({super.key, this.onReplace, this.onSave});

  final VoidCallback? onReplace;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
    );
    const padding = EdgeInsets.symmetric(
      horizontal: AppConstants.spacingLarge,
      vertical: AppConstants.spacingMedium,
    );

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppConstants.spacingMedium,
      runSpacing: AppConstants.spacingSmall,
      children: [
        OutlinedButton.icon(
          onPressed: onReplace,
          icon: const Icon(Icons.sync, size: 20),
          label: const Text('Replace Image'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            side: const BorderSide(color: AppColors.navy),
            padding: padding,
            shape: shape,
          ),
        ),
        FilledButton.icon(
          onPressed: onSave,
          icon: const Icon(Icons.save_outlined, size: 20),
          label: const Text('Save report'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brandBlue,
            foregroundColor: AppColors.surface,
            padding: padding,
            shape: shape,
          ),
        ),
      ],
    );
  }
}
