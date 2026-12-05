import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/database/file_store.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import '../data/report.dart';
import 'report_paper.dart';
import 'report_toolbar.dart';

class ReportPreviewPanel extends StatelessWidget {
  const ReportPreviewPanel({
    super.key,
    this.detail,
    this.fileStore,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.hasAnyReports = true,
    this.onStartAnalysis,
    this.onExportPdf,
    this.onOpenSourceSession,
  });

  final ReportDetail? detail;
  final FileStore? fileStore;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final bool hasAnyReports;
  final VoidCallback? onStartAnalysis;
  final ValueChanged<ReportDetail>? onExportPdf;
  final ValueChanged<ReportDetail>? onOpenSourceSession;

  void _openReportDialog(BuildContext context, ReportDetail current) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.sidebarSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780, maxHeight: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingMedium,
                  vertical: AppConstants.spacingSmall,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Close preview',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.sidebarDivider),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppConstants.spacingLarge),
                  child: ReportPaper(detail: current, fileStore: fileStore),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return ErrorState(message: errorMessage!, onRetry: onRetry);
    }

    final current = detail;
    if (current == null) {
      return hasAnyReports
          ? const EmptyState(
              icon: Icons.search_off_outlined,
              title: 'No matching reports',
              message: 'Select a report from the list or adjust your filters.',
            )
          : EmptyState(
              icon: Icons.description_outlined,
              title: 'No reports yet',
              message: 'No reports yet. Run an analysis to create one.',
              actionLabel: 'Start analysis',
              actionIcon: Icons.science_outlined,
              onAction: onStartAnalysis,
            );
    }

    final isReal = !current.isDemo;

    final toolbar = ReportToolbar(
      onOpen: isReal ? () => _openReportDialog(context, current) : null,
      openTooltip: isReal
          ? 'Open full report view'
          : 'Only available for real saved reports',
      onExport: () => onExportPdf?.call(current),
      exportTooltip: 'Export report as PDF and save a local copy',
      onOpenSession: isReal ? () => onOpenSourceSession?.call(current) : null,
      openSessionTooltip: isReal
          ? 'Open linked session in Patient Details'
          : 'Demo report has no linked patient session',
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth < 400
            ? AppConstants.spacingSmall
            : AppConstants.spacingLarge;
        final paper = ColoredBox(
          color: AppColors.sidebarBorder,
          child: Padding(
            padding: EdgeInsets.all(padding),
            child: Center(
              child: ReportPaper(detail: current, fileStore: fileStore),
            ),
          ),
        );

        if (constraints.maxHeight < 180) {
          return SingleChildScrollView(
            key: ValueKey(current.report.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                toolbar,
                const Divider(height: 1, color: AppColors.sidebarDivider),
                paper,
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            toolbar,
            const Divider(height: 1, color: AppColors.sidebarDivider),
            Expanded(
              child: ColoredBox(
                color: AppColors.sidebarBorder,
                child: SingleChildScrollView(
                  key: ValueKey(current.report.id),
                  padding: EdgeInsets.all(padding),
                  child: Center(
                    child: ReportPaper(detail: current, fileStore: fileStore),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
