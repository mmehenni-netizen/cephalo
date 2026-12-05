import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

/// One table line, used for both the header and patient rows.
class PatientRow extends StatelessWidget {
  const PatientRow({
    super.key,
    required this.cells,
    this.header = false,
    this.onTap,
  });

  final List<Widget> cells;
  final bool header;
  final VoidCallback? onTap;

  static const _flex = [4, 2, 2, 1, 1];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: header ? AppColors.sidebarHover : AppColors.sidebarSurface,
      child: InkWell(
        hoverColor: AppColors.sidebarHover,
        onTap: onTap,
        child: Container(
          height: header ? 52 : 64,
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingLarge),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.sidebarDivider)),
          ),
          child: DefaultTextStyle(
            style: header
                ? AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)
                : AppTextStyles.body,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: Row(
              children: [
                for (var i = 0; i < cells.length; i++)
                  Expanded(
                    flex: _flex[i],
                    child: Align(alignment: Alignment.centerLeft, child: cells[i]),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
