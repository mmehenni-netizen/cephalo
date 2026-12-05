import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';

class ReportToolbar extends StatelessWidget {
  const ReportToolbar({
    super.key,
    this.onOpen,
    this.openTooltip = 'Open report preview',
    this.onExport,
    this.exportTooltip = 'Export PDF',
    this.onOpenSession,
    this.openSessionTooltip = 'Open source patient session',
  });

  final VoidCallback? onOpen;
  final String openTooltip;
  final VoidCallback? onExport;
  final String exportTooltip;
  final VoidCallback? onOpenSession;
  final String openSessionTooltip;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: AppColors.navy,
      side: const BorderSide(color: AppColors.sidebarDivider),
      padding: const EdgeInsets.all(AppConstants.spacingMedium),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingMedium),
      child: Wrap(
        spacing: AppConstants.spacingSmall,
        runSpacing: AppConstants.spacingSmall,
        children: [
          Tooltip(
            message: openTooltip,
            child: OutlinedButton(
              style: style,
              onPressed: onOpen,
              child: const Text('Open Report', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          Tooltip(
            message: exportTooltip,
            child: OutlinedButton(
              style: style,
              onPressed: onExport,
              child: const Text('Export PDF', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          Tooltip(
            message: openSessionTooltip,
            child: OutlinedButton.icon(
              style: style,
              onPressed: onOpenSession,
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('Open Source Session', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }
}
