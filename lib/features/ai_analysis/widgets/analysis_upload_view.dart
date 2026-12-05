import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/image_selection.dart';
import 'section_card.dart';

/// Upload step of the AI Analysis flow with immediate validation and preview.
class AnalysisUploadView extends StatelessWidget {
  const AnalysisUploadView({
    super.key,
    required this.onChooseImage,
    this.onRemoveImage,
    this.image,
    this.imageMissing = false,
    this.errorMessage,
    this.isChoosing = false,
  });

  final VoidCallback onChooseImage;
  final VoidCallback? onRemoveImage;
  final PickedImage? image;
  final bool imageMissing;
  final String? errorMessage;
  final bool isChoosing;

  @override
  Widget build(BuildContext context) {
    final current = image;
    if (current != null || imageMissing) {
      return _UploadedPreview(
        image: current,
        imageMissing: imageMissing,
        errorMessage: errorMessage,
        isChoosing: isChoosing,
        onReplace: onChooseImage,
        onRemove: onRemoveImage,
      );
    }

    return SectionCard(
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 380),
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        decoration: BoxDecoration(
          color: AppColors.sidebarHover,
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          border: Border.all(
            color: AppColors.brandBlue.withValues(alpha: 0.2),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.sidebarActive,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_upload_outlined,
                    size: 36,
                    color: AppColors.brandBlue,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLarge),
                Text(
                  'Drag a file here or choose one',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                ),
                const SizedBox(height: AppConstants.spacingSmall),
                Text(
                  'Accepted formats: JPG, PNG · Max file size: ${AppConstants.maxImageSizeLabel}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: AppColors.navyMuted),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: AppConstants.spacingMedium),
                  _UploadErrorBanner(message: errorMessage!),
                ],
                const SizedBox(height: AppConstants.spacingLarge),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppConstants.spacingMedium,
                  runSpacing: AppConstants.spacingSmall,
                  children: [
                    Tooltip(
                      message: isChoosing
                          ? 'File picker is busy'
                          : 'Browse computer for a JPG or PNG image',
                      child: FilledButton.icon(
                        onPressed: isChoosing ? null : onChooseImage,
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: Text(
                          errorMessage != null ? 'Choose another file' : 'Choose file',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandBlue,
                          foregroundColor: AppColors.surface,
                          disabledBackgroundColor: AppColors.sidebarDivider,
                          disabledForegroundColor: AppColors.navyMuted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spacingLarge,
                            vertical: AppConstants.spacingMedium,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UploadErrorBanner extends StatelessWidget {
  const _UploadErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spacingMedium),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: AppColors.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 20, color: AppColors.error),
          const SizedBox(width: AppConstants.spacingSmall),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadedPreview extends StatelessWidget {
  const _UploadedPreview({
    required this.image,
    required this.imageMissing,
    required this.onReplace,
    required this.onRemove,
    this.errorMessage,
    this.isChoosing = false,
  });

  final PickedImage? image;
  final bool imageMissing;
  final VoidCallback onReplace;
  final VoidCallback? onRemove;
  final String? errorMessage;
  final bool isChoosing;

  @override
  Widget build(BuildContext context) {
    final current = image;
    final sizeMb = current == null
        ? '0.00'
        : (current.sizeBytes / (1024 * 1024)).toStringAsFixed(2);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppConstants.spacingMedium,
            runSpacing: AppConstants.spacingSmall,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppConstants.spacingSmall,
                    children: [
                      Text(
                        current?.name ?? 'Image file not found',
                        style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                      ),
                      if (current?.isDemo ?? false)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spacingSmall,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.sidebarActive,
                            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                          ),
                          child: Text(
                            'Demo data',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.brandBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (current != null && !imageMissing)
                    Text(
                      '${current.widthPx} × ${current.heightPx} px${current.sizeBytes > 0 ? ' · $sizeMb MB' : ''}',
                      style: AppTextStyles.caption,
                    )
                  else
                    Text(
                      'The stored file is missing from disk. Replace image to continue.',
                      style: AppTextStyles.caption.copyWith(color: AppColors.error),
                    ),
                ],
              ),
              Wrap(
                spacing: AppConstants.spacingSmall,
                runSpacing: AppConstants.spacingSmall,
                children: [
                  Tooltip(
                    message: isChoosing ? 'Picker busy' : 'Choose a different radiograph',
                    child: OutlinedButton.icon(
                      onPressed: isChoosing ? null : onReplace,
                      icon: const Icon(Icons.sync, size: 18),
                      label: const Text('Replace image'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: AppColors.sidebarDivider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: onRemove == null
                        ? 'Cannot remove image right now'
                        : 'Delete draft session and remove image',
                    child: OutlinedButton.icon(
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Remove'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.sidebarDivider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: AppConstants.spacingMedium),
            _UploadErrorBanner(message: errorMessage!),
          ],
          const SizedBox(height: AppConstants.spacingMedium),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            child: ColoredBox(
              color: AppColors.navy,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: current == null || imageMissing
                    ? Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingExtraLarge),
                        child: Center(
                          child: Text(
                            'Image file not found',
                            style: AppTextStyles.body.copyWith(color: AppColors.surface),
                          ),
                        ),
                      )
                    : Image(
                        image: current.provider,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Padding(
                          padding: const EdgeInsets.all(AppConstants.spacingExtraLarge),
                          child: Center(
                            child: Text(
                              'Image file not found',
                              style: AppTextStyles.body.copyWith(color: AppColors.surface),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
