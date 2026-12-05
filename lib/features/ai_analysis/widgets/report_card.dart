import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/analysis_data.dart';
import 'ai_disclaimer.dart';
import 'analysis_empty_view.dart';
import 'measurements_list.dart';
import 'section_card.dart';
import 'summary_box.dart';

class ReportCard extends StatelessWidget {
  const ReportCard({
    super.key,
    required this.summary,
    required this.measurements,
    this.mmPerPixel,
    this.isDemo = false,
    this.onSaveReport,
    this.onMeasurementTap,
  });

  final String summary;
  final List<Measurement> measurements;
  final double? mmPerPixel;
  final bool isDemo;
  final VoidCallback? onSaveReport;
  final ValueChanged<Measurement>? onMeasurementTap;

  @override
  Widget build(BuildContext context) {
    final heading = AppTextStyles.sectionTitle.copyWith(color: AppColors.navy);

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
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppConstants.spacingSmall,
                children: [
                  Text(
                    'Analysis Report',
                    style: heading,
                  ),
                  if (isDemo) const _DemoBadge(),
                ],
              ),
              if (onSaveReport != null)
                FilledButton.icon(
                  onPressed: onSaveReport,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Save report'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandBlue,
                    foregroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMedium),
          SummaryBox(text: summary),
          const SizedBox(height: AppConstants.spacingLarge),
          Text('Measurements', style: heading),
          const SizedBox(height: AppConstants.spacingSmall),
          if (measurements.isNotEmpty)
            MeasurementsList(
              items: measurements,
              mmPerPixel: mmPerPixel,
              onTap: onMeasurementTap,
            )
          else
            const AnalysisEmptyView(
              message: 'No measurements recorded yet (detection not connected).',
            ),
          const Divider(height: AppConstants.spacingExtraLarge, color: AppColors.sidebarDivider),
          const AiDisclaimer(),
        ],
      ),
    );
  }
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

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
      ),
      child: Text(
        'Demo data',
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.brandBlue,
        ),
      ),
    );
  }
}
