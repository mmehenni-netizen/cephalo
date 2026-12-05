import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class SummaryBox extends StatelessWidget {
  const SummaryBox({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMedium),
      decoration: BoxDecoration(
        color: AppColors.sidebarActive,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Summary', style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy)),
          const SizedBox(height: AppConstants.spacingSmall),
          Text(text, style: AppTextStyles.body.copyWith(color: AppColors.navyMuted, height: 1.5)),
        ],
      ),
    );
  }
}
