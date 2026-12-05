import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

/// Compact, readable error state shown when an image cannot be loaded.
class AnalysisErrorView extends StatelessWidget {
  const AnalysisErrorView({
    super.key,
    this.message = 'The analysis could not be completed.',
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMedium),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 28,
                color: AppColors.error,
              ),
              const SizedBox(height: AppConstants.spacingSmall),
              Text(
                message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontSize: 13,
                  height: 1.35,
                  color: AppColors.navy,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppConstants.spacingSmall),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandBlue,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
