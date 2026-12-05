import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import '../data/analysis_data.dart';
import 'calibration_card.dart';
import 'measurements_list.dart';
import 'section_card.dart';

/// Step 4 of AI Analysis: optional calibration and computed measurements.
class AnalysisMeasurementsStep extends StatelessWidget {
  const AnalysisMeasurementsStep({
    super.key,
    required this.isDemo,
    required this.measurements,
    required this.mmPerPixel,
    required this.onCalibrationChanged,
  });

  final bool isDemo;
  final List<Measurement> measurements;
  final double? mmPerPixel;
  final void Function(double? value, bool hasError) onCalibrationChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppConstants.spacingSmall,
                children: [
                  Text(
                    'Cephalometric measurements',
                    style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                  ),
                  if (isDemo)
                    Container(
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
                          color: AppColors.brandBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMedium),
              if (measurements.isEmpty)
                const EmptyState(
                  icon: Icons.architecture_outlined,
                  title: 'No measurements available',
                  message:
                      'Angles are only shown when the model returns all required '
                      'landmarks and the geometry passes validation.',
                )
              else
                MeasurementsList(
                  items: measurements,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spacingMedium),
        CalibrationCard(
          initialValue: mmPerPixel,
          onChanged: onCalibrationChanged,
        ),
      ],
    );
  }
}
