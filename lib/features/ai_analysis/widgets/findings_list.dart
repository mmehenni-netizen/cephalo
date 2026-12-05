import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class FindingsList extends StatelessWidget {
  const FindingsList({super.key, required this.findings});

  final List<String> findings;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final finding in findings)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                const Icon(Icons.circle, size: 7, color: AppColors.navy),
                const SizedBox(width: AppConstants.spacingMedium),
                Expanded(
                  child: Text(finding,
                      style: AppTextStyles.body.copyWith(color: AppColors.navyMuted)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
