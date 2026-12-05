import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import 'package:odf_ai/features/reports/data/report.dart';

class ReportsTab extends StatelessWidget {
  const ReportsTab({
    super.key,
    required this.reports,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onViewReport,
    this.onStartFirstAnalysis,
  });

  final List<ReportListItem> reports;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final ValueChanged<ReportListItem>? onViewReport;
  final VoidCallback? onStartFirstAnalysis;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return ErrorState(
        message: errorMessage!,
        onRetry: onRetry,
      );
    }
    if (reports.isEmpty) {
      return EmptyState(
        icon: Icons.description_outlined,
        title: 'No reports yet',
        message: 'Run an analysis and save a report to see it listed here.',
        actionLabel: 'Start first analysis',
        actionIcon: Icons.auto_awesome_outlined,
        onAction: onStartFirstAnalysis,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppConstants.spacingMedium),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.sidebarDivider),
      itemBuilder: (_, index) {
        final report = reports[index];
        return ListTile(
          hoverColor: AppColors.sidebarHover,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          ),
          leading: const Icon(Icons.description_outlined, color: AppColors.navy),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  report.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                ),
              ),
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
                  report.status.label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.brandBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Text(
            report.dateLabel,
            style: AppTextStyles.caption,
          ),
          trailing: const Icon(Icons.arrow_forward, size: 18, color: AppColors.navy),
          onTap: onViewReport == null ? null : () => onViewReport!(report),
        );
      },
    );
  }
}
