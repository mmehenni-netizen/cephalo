import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';

class MeasurementsTable extends StatelessWidget {
  const MeasurementsTable({super.key, required this.items});

  final List<MeasurementRecord> items;

  TableRow _row(List<String> cells, {bool header = false}) => TableRow(
    decoration: BoxDecoration(color: header ? AppColors.sidebarHover : null),
    children: [
      for (final cell in cells)
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            cell,
            style: header
                ? AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)
                : AppTextStyles.body,
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('No measurements recorded', style: AppTextStyles.caption),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const minWidth = 360.0;
        final width = constraints.maxWidth > minWidth
            ? constraints.maxWidth
            : minWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(2.4),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
              },
              border: const TableBorder(
                horizontalInside: BorderSide(color: AppColors.sidebarDivider),
                bottom: BorderSide(color: AppColors.sidebarDivider),
              ),
              children: [
                _row(['Measurement', 'Value', 'Unit'], header: true),
                for (final m in items)
                  _row([
                    m.label,
                    m.label.contains('(Unavailable)')
                        ? 'Unavailable'
                        : m.value.toStringAsFixed(1),
                    m.label.contains('(Unavailable)') ? '—' : m.unit,
                  ]),
              ],
            ),
          ),
        );
      },
    );
  }
}
