import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

/// Shown at startup when `PRAGMA integrity_check` fails. Never deletes the file.
class DatabaseErrorScreen extends StatelessWidget {
  const DatabaseErrorScreen({
    super.key,
    required this.databasePath,
  });

  final String databasePath;

  Future<void> _copyPath(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: databasePath));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Database path copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.all(AppConstants.spacingLarge),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                border: Border.all(color: AppColors.error),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(Icons.warning_amber_rounded,
                        size: 40, color: AppColors.error),
                  ),
                  const SizedBox(height: AppConstants.spacingMedium),
                  Text(
                    'The database appears damaged',
                    style: AppTextStyles.pageTitle.copyWith(color: AppColors.navy),
                  ),
                  const SizedBox(height: AppConstants.spacingSmall),
                  Text(
                    'The local database failed its startup integrity check. Your file has been left untouched so data can be recovered.',
                    style: AppTextStyles.body.copyWith(color: AppColors.navyMuted),
                  ),
                  const SizedBox(height: AppConstants.spacingMedium),
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spacingMedium),
                    decoration: BoxDecoration(
                      color: AppColors.sidebarHover,
                      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                      border: Border.all(color: AppColors.sidebarDivider),
                    ),
                    child: SelectableText(
                      databasePath,
                      style: AppTextStyles.caption.copyWith(color: AppColors.navy),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingLarge),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () => _copyPath(context),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy path'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandBlue,
                        foregroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
