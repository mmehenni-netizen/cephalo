import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

/// Shared page header used across top-level screens.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
    this.statusBadge,
  });

  final String title;
  final String subtitle;
  final Widget? action;
  final Widget? statusBadge;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppConstants.spacingMedium,
      runSpacing: AppConstants.spacingMedium,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppConstants.spacingSmall,
              runSpacing: AppConstants.spacingSmall,
              children: [
                Text(
                  title,
                  style: AppTextStyles.pageTitle.copyWith(color: AppColors.navy),
                ),
                ?statusBadge,
              ],
            ),
            const SizedBox(height: AppConstants.spacingSmall),
            Text(
              subtitle,
              style: AppTextStyles.body.copyWith(color: AppColors.navyMuted),
            ),
          ],
        ),
        ?action,
      ],
    );
  }
}
