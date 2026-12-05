import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/report.dart';

class ReportListTile extends StatelessWidget {
  const ReportListTile({
    super.key,
    required this.report,
    required this.selected,
    required this.onTap,
  });

  final ReportListItem report;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.sidebarActive : AppColors.sidebarSurface,
      child: InkWell(
        hoverColor: AppColors.sidebarHover,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spacingMedium),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                width: 3,
                color: selected ? AppColors.brandBlue : AppColors.surface.withValues(alpha: 0),
              ),
              bottom: const BorderSide(color: AppColors.sidebarDivider),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.description_outlined, size: 20, color: AppColors.navy),
              const SizedBox(width: AppConstants.spacingSmall),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.patientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppConstants.spacingSmall,
                      runSpacing: 4,
                      children: [
                        Text(
                          report.dateLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                        _ChipLabel(
                          text: report.status.label,
                          background: report.status == ReportStatus.draft
                              ? AppColors.sidebarHover
                              : AppColors.sidebarActive,
                          foreground: report.status == ReportStatus.draft
                              ? AppColors.warning
                              : AppColors.brandBlue,
                        ),
                        if (report.isDemo)
                          const _ChipLabel(
                            text: 'Demo',
                            background: AppColors.sidebarHover,
                            foreground: AppColors.navyMuted,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipLabel extends StatelessWidget {
  const _ChipLabel({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSmall,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
