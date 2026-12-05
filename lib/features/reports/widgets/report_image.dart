import 'dart:io';

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class ReportImage extends StatelessWidget {
  const ReportImage({
    super.key,
    this.asset,
    this.file,
  });

  final String? asset;
  final File? file;

  static Widget _placeholder(String message) => Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMedium),
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.surface),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final path = asset?.trim();
    Widget child;
    if (file != null && file!.existsSync()) {
      child = Image.file(
        file!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _placeholder('Image file not found'),
      );
    } else if (path != null && path.isNotEmpty) {
      child = Image.asset(
        path,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _placeholder('Image file not found'),
      );
    } else {
      child = _placeholder('Image file not found');
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: ColoredBox(
        color: AppColors.navy,
        child: AspectRatio(
          aspectRatio: 1.3,
          child: child,
        ),
      ),
    );
  }
}
