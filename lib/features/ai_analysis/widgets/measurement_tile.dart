import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/analysis_data.dart';

class MeasurementTile extends StatelessWidget {
  const MeasurementTile({
    super.key,
    required this.measurement,
    this.mmPerPixel,
    this.onTap,
  });

  final Measurement measurement;
  final double? mmPerPixel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final valueText = measurement.displayValue(mmPerPixel);
    final isUncalibrated = measurement.isLinear && mmPerPixel == null;

    return InkWell(
      onTap: onTap,
      hoverColor: AppColors.sidebarHover,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingSmall),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.sidebarActive,
                borderRadius: BorderRadius.circular(AppConstants.spacingSmall),
              ),
              child: Icon(measurement.icon, size: 20, color: AppColors.navy),
            ),
            const SizedBox(width: AppConstants.spacingMedium),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(measurement.label, style: AppTextStyles.body.copyWith(color: AppColors.navyMuted)),
                  if (measurement.detail != null)
                    Text(measurement.detail!, style: AppTextStyles.caption.copyWith(color: AppColors.navyMuted)),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                valueText,
                style: isUncalibrated
                    ? AppTextStyles.caption.copyWith(color: AppColors.warning)
                    : AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: AppColors.navy),
          ],
        ),
      ),
    );
  }
}
