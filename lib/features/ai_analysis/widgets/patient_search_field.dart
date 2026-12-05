import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class PatientSearchField extends StatelessWidget {
  const PatientSearchField({super.key, this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: TextField(
        onChanged: onChanged,
        style: AppTextStyles.body,
        decoration: InputDecoration(
          hintText: 'Search patient...',
          hintStyle: AppTextStyles.caption,
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.navyMuted),
          filled: true,
          fillColor: AppColors.sidebarSurface,
          isDense: true,
          enabledBorder: _border(AppColors.sidebarDivider),
          focusedBorder: _border(AppColors.brandBlue),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: color),
      );
}
