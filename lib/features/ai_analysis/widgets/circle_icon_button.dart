import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.background = AppColors.sidebarHover,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: background,
        foregroundColor: AppColors.navy,
        fixedSize: const Size(44, 44),
      ),
    );
  }
}
