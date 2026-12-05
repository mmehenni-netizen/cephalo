import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'bordered_box.dart';

/// List beside preview on wide windows, stacked on narrow ones.
class ReportsLayout extends StatelessWidget {
  const ReportsLayout({super.key, required this.list, required this.preview});

  final Widget list;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return BorderedBox(
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < 800) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 460, child: list),
                  const Divider(height: 1, color: AppColors.sidebarDivider),
                  SizedBox(height: 600, child: preview),
                ],
              ),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 300, child: list),
              const VerticalDivider(width: 1, color: AppColors.sidebarDivider),
              Expanded(child: preview),
            ],
          );
        },
      ),
    );
  }
}
