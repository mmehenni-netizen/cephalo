import 'dart:io';

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/database/file_store.dart';
import 'package:odf_ai/core/database/time_utils.dart';
import '../data/report.dart';
import 'measurements_table.dart';
import 'report_image.dart';

class ReportPaper extends StatelessWidget {
  const ReportPaper({super.key, required this.detail, this.fileStore});

  final ReportDetail detail;
  final FileStore? fileStore;

  @override
  Widget build(BuildContext context) {
    final title = AppTextStyles.sectionTitle.copyWith(color: AppColors.navy);
    final headerTag = detail.isDemo
        ? 'SESSION REPORT · DEMONSTRATION'
        : 'SESSION REPORT · ${detail.report.status.label.toUpperCase()}';

    final File? resolvedFile = detail.isDemo
        ? null
        : fileStore?.resolveExistingFile(detail.session.originalImagePath);

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth < 360
            ? AppConstants.spacingMedium
            : AppConstants.spacingLarge;
        return Container(
          constraints: const BoxConstraints(maxWidth: 720),
          padding: EdgeInsets.all(padding),
          color: AppColors.sidebarSurface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppConstants.spacingSmall,
                children: [
                  Text('Cephalo', style: title),
                  if (detail.isDemo)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingSmall,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.sidebarActive,
                        borderRadius: BorderRadius.circular(
                          AppConstants.cardRadius,
                        ),
                      ),
                      child: Text(
                        'Demo data',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.brandBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const Divider(
                height: AppConstants.spacingExtraLarge,
                color: AppColors.sidebarDivider,
              ),
              Text(headerTag, style: AppTextStyles.caption),
              const SizedBox(height: AppConstants.spacingSmall),
              Text(detail.report.title, style: title),
              const SizedBox(height: AppConstants.spacingSmall),
              Text(
                '${detail.patient.fullName} · ${detail.patient.shortId} · ${TimeUtils.formatDisplayDate(detail.session.sessionDate)}',
                style: AppTextStyles.body,
              ),
              if (detail.patient.familyName.isNotEmpty ||
                  detail.patient.address.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    [
                      if (detail.patient.familyName.isNotEmpty)
                        'Family name: ${detail.patient.familyName}',
                      if (detail.patient.address.isNotEmpty)
                        'Address: ${detail.patient.address}',
                    ].join(' / '),
                    style: AppTextStyles.caption,
                  ),
                ),
              const SizedBox(height: AppConstants.spacingMedium),
              ReportImage(asset: detail.demoImageAsset, file: resolvedFile),
              const SizedBox(height: AppConstants.spacingLarge),
              Text('Analysis summary', style: title),
              const SizedBox(height: AppConstants.spacingSmall),
              Text(
                detail.session.summary ?? 'No summary recorded.',
                style: AppTextStyles.body,
              ),
              if (detail.session.findings.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spacingMedium),
                Text('Findings', style: title),
                const SizedBox(height: AppConstants.spacingSmall),
                for (final f in detail.session.findings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $f', style: AppTextStyles.body),
                  ),
              ],
              const SizedBox(height: AppConstants.spacingMedium),
              MeasurementsTable(items: detail.session.measurements),
            ],
          ),
        );
      },
    );
  }
}
