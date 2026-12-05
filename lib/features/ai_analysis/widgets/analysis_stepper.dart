import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/analysis_step.dart';

/// Horizontal five-step progress indicator for AI Analysis.
class AnalysisStepper extends StatelessWidget {
  const AnalysisStepper({
    super.key,
    required this.currentStep,
    this.onStepSelected,
  });

  final AnalysisStep currentStep;
  final ValueChanged<AnalysisStep>? onStepSelected;

  @override
  Widget build(BuildContext context) {
    const steps = AnalysisStep.values;
    final currentIndex = steps.indexOf(currentStep);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMedium,
        vertical: AppConstants.spacingMedium,
      ),
      decoration: BoxDecoration(
        color: AppColors.sidebarSurface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: AppColors.sidebarDivider),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Container(
                  width: AppConstants.spacingLarge,
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: AppConstants.spacingSmall),
                  color: i <= currentIndex ? AppColors.brandBlue : AppColors.sidebarDivider,
                ),
              _StepItem(
                index: i + 1,
                label: steps[i].label,
                isCompleted: i < currentIndex,
                isCurrent: i == currentIndex,
                onTap: onStepSelected != null && i < currentIndex
                    ? () => onStepSelected!(steps[i])
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.index,
    required this.label,
    required this.isCompleted,
    required this.isCurrent,
    this.onTap,
  });

  final int index;
  final String label;
  final bool isCompleted;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final badgeBg = isCurrent || isCompleted
        ? AppColors.brandBlue
        : AppColors.sidebarHover;
    final badgeFg = isCurrent || isCompleted
        ? AppColors.surface
        : AppColors.navyMuted;
    final textColor = isCurrent
        ? AppColors.brandBlue
        : isCompleted
            ? AppColors.navy
            : AppColors.navyMuted;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeBg,
            shape: BoxShape.circle,
          ),
          child: isCompleted
              ? const Icon(Icons.check, size: 14, color: AppColors.surface)
              : Text(
                  '$index',
                  style: AppTextStyles.caption.copyWith(
                    color: badgeFg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        const SizedBox(width: AppConstants.spacingSmall),
        Text(
          label,
          style: AppTextStyles.body.copyWith(
            color: textColor,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: content,
      ),
    );
  }
}
