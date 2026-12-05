import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';

class LandmarkDot extends StatelessWidget {
  const LandmarkDot({
    super.key,
    this.isSelected = false,
    this.onTap,
  });

  final bool isSelected;
  final VoidCallback? onTap;

  static const double size = 12;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: isSelected ? size + 4 : size,
      height: isSelected ? size + 4 : size,
      decoration: BoxDecoration(
        color: isSelected ? AppColors.warning : AppColors.brandBlue,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.surface,
          width: isSelected ? 2 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.7),
            blurRadius: isSelected ? 8 : 5,
          ),
        ],
      ),
    );

    if (onTap == null) return dot;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: dot,
      ),
    );
  }
}
