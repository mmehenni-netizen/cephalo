import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_constants.dart';

/// Side by side on wide screens, stacked on narrow ones.
class AnalysisLayout extends StatelessWidget {
  const AnalysisLayout({super.key, required this.radiograph, this.report});

  final Widget radiograph;
  final Widget? report;

  @override
  Widget build(BuildContext context) {
    if (report == null) return radiograph;

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              radiograph,
              const SizedBox(height: AppConstants.spacingMedium),
              report!,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 56, child: radiograph),
            const SizedBox(width: AppConstants.spacingMedium),
            Expanded(flex: 44, child: report!),
          ],
        );
      },
    );
  }
}
