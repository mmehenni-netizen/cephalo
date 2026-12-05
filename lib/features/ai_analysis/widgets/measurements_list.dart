import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import '../data/analysis_data.dart';
import 'measurement_tile.dart';

class MeasurementsList extends StatelessWidget {
  const MeasurementsList({
    super.key,
    required this.items,
    this.mmPerPixel,
    this.onTap,
  });

  final List<Measurement> items;
  final double? mmPerPixel;
  final ValueChanged<Measurement>? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sidebarSurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        side: const BorderSide(color: AppColors.sidebarDivider),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 64, color: AppColors.sidebarDivider),
            MeasurementTile(
              measurement: items[i],
              mmPerPixel: mmPerPixel,
              onTap: onTap == null ? null : () => onTap!(items[i]),
            ),
          ],
        ],
      ),
    );
  }
}
