import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class AiDisclaimer extends StatelessWidget {
  const AiDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.info_outline, size: 20, color: AppColors.brandBlue),
        const SizedBox(width: AppConstants.spacingSmall),
        Expanded(
          child: Text('AI-generated. Requires professional review.',
              style: AppTextStyles.caption.copyWith(color: AppColors.navyMuted)),
        ),
      ],
    );
  }
}
