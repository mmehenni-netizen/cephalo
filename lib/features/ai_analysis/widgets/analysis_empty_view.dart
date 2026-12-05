import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

/// Empty state shown when there is no data to display yet.
class AnalysisEmptyView extends StatelessWidget {
  const AnalysisEmptyView({super.key, this.message = 'No data available yet.'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_outlined, size: 48, color: AppColors.navyMuted),
            const SizedBox(height: AppConstants.spacingMedium),
            Text(
              message,
              style: AppTextStyles.body.copyWith(color: AppColors.navyMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
