import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

/// Loading state shown while the radiograph or the analysis is running.
class AnalysisLoadingView extends StatelessWidget {
  const AnalysisLoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.brandBlue),
          if (message != null) ...[
            const SizedBox(height: AppConstants.spacingMedium),
            Text(
              message!,
              style: AppTextStyles.body.copyWith(color: AppColors.navyMuted),
            ),
          ],
        ],
      ),
    );
  }
}
