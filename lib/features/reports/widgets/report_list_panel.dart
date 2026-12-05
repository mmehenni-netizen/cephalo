import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import '../data/report.dart';
import 'report_list_tile.dart';

class ReportListPanel extends StatelessWidget {
  const ReportListPanel({
    super.key,
    required this.filters,
    required this.reports,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.hasAnyReports = true,
    required this.selectedId,
    required this.onSelected,
    this.onStartAnalysis,
  });

  final Widget filters;
  final List<ReportListItem> reports;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final bool hasAnyReports;
  final String? selectedId;
  final ValueChanged<ReportListItem> onSelected;
  final VoidCallback? onStartAnalysis;

  @override
  Widget build(BuildContext context) {
    final countLabel = reports.length == 1 ? '1 report' : '${reports.length} reports';
    final emptyState = hasAnyReports
        ? const EmptyState(
            icon: Icons.search_off_outlined,
            title: 'No matching reports',
            message: 'Try clearing your search or selecting another patient filter.',
          )
        : EmptyState(
            icon: Icons.description_outlined,
            title: 'No reports yet',
            message: 'No reports yet. Run an analysis to create one.',
            actionLabel: 'Start analysis',
            actionIcon: Icons.science_outlined,
            onAction: onStartAnalysis,
          );

    Widget body;
    if (isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (errorMessage != null) {
      body = ErrorState(message: errorMessage!, onRetry: onRetry);
    } else if (reports.isEmpty) {
      body = emptyState;
    } else {
      body = ListView.builder(
        itemCount: reports.length,
        itemBuilder: (_, i) => ReportListTile(
          report: reports[i],
          selected: reports[i].id == selectedId,
          onTap: () => onSelected(reports[i]),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < 280) {
          return ListView(
            children: [
              filters,
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMedium),
                child: Text(countLabel, style: AppTextStyles.caption),
              ),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(AppConstants.spacingLarge),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (errorMessage != null)
                ErrorState(message: errorMessage!, onRetry: onRetry)
              else if (reports.isEmpty)
                emptyState
              else
                for (final report in reports)
                  ReportListTile(
                    report: report,
                    selected: report.id == selectedId,
                    onTap: () => onSelected(report),
                  ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            filters,
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMedium,
                vertical: AppConstants.spacingSmall,
              ),
              child: Text(countLabel, style: AppTextStyles.caption),
            ),
            Expanded(child: body),
          ],
        );
      },
    );
  }
}
