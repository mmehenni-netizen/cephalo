import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/page_header.dart';

class AnalysisHeader extends StatelessWidget {
  const AnalysisHeader({super.key, this.isDraft = false});

  final bool isDraft;

  @override
  Widget build(BuildContext context) {
    return PageHeader(
      title: 'AI Analysis',
      subtitle: 'Automatic cephalometric landmark detection and analysis',
      statusBadge: isDraft ? const _DraftBadge() : null,
    );
  }
}

class _DraftBadge extends StatelessWidget {
  const _DraftBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSmall,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.sidebarActive,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.3)),
      ),
      child: Text(
        'Draft',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.brandBlue,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
