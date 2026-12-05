import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';

/// Step navigation footer with Back and Next/Save buttons and disabled tooltips.
class AnalysisStepActions extends StatelessWidget {
  const AnalysisStepActions({
    super.key,
    required this.onBack,
    required this.backTooltip,
    required this.onNext,
    required this.nextLabel,
    required this.nextTooltip,
    this.nextIcon = Icons.arrow_forward,
    this.showBack = true,
  });

  final VoidCallback? onBack;
  final String backTooltip;
  final VoidCallback? onNext;
  final String nextLabel;
  final String nextTooltip;
  final IconData nextIcon;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
    );

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppConstants.spacingMedium,
      runSpacing: AppConstants.spacingSmall,
      children: [
        if (showBack)
          Tooltip(
            message: backTooltip,
            child: OutlinedButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Back'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.sidebarDivider),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingLarge,
                  vertical: AppConstants.spacingMedium,
                ),
                shape: shape,
              ),
            ),
          )
        else
          const SizedBox.shrink(),
        Tooltip(
          message: nextTooltip,
          child: FilledButton.icon(
            onPressed: onNext,
            icon: Icon(nextIcon, size: 18),
            label: Text(nextLabel),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              foregroundColor: AppColors.surface,
              disabledBackgroundColor: AppColors.sidebarDivider,
              disabledForegroundColor: AppColors.navyMuted,
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingLarge,
                vertical: AppConstants.spacingMedium,
              ),
              shape: shape,
            ),
          ),
        ),
      ],
    );
  }
}
