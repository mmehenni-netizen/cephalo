import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class PatientErrorView extends StatelessWidget {
  const PatientErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 36, color: AppColors.error),
            const SizedBox(height: AppConstants.spacingSmall),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.navy),
            ),
            const SizedBox(height: AppConstants.spacingMedium),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
