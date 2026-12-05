import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/odf_logo_mark.dart';
import 'package:odf_ai/core/widgets/pulse_icon.dart';
import 'package:odf_ai/core/widgets/sidebar_item.dart';

enum SidebarDestination { aiAnalysis, reports, patients, settings, help }

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final SidebarDestination selected;
  final ValueChanged<SidebarDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConstants.sidebarWidth,
      height: double.infinity,
      padding: const EdgeInsets.only(left: 16, top: 28, right: 16, bottom: 24),
      decoration: BoxDecoration(
        color: AppColors.sidebarSurface,
        borderRadius: BorderRadius.circular(AppConstants.sidebarRadius),
        border: Border.all(color: AppColors.sidebarBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SidebarHeader(),
                    const SizedBox(height: 32),
                    SidebarItem(
                      icon: const PulseIcon(),
                      label: 'AI Analysis',
                      isSelected: selected == SidebarDestination.aiAnalysis,
                      onTap: () => onSelected(SidebarDestination.aiAnalysis),
                    ),
                    const SizedBox(height: AppConstants.sidebarItemGap),
                    SidebarItem(
                      icon: const Icon(Icons.description_outlined),
                      label: 'Reports',
                      isSelected: selected == SidebarDestination.reports,
                      onTap: () => onSelected(SidebarDestination.reports),
                    ),
                    const SizedBox(height: AppConstants.sidebarItemGap),
                    SidebarItem(
                      icon: const Icon(Icons.folder_outlined),
                      label: 'Patients',
                      isSelected: selected == SidebarDestination.patients,
                      onTap: () => onSelected(SidebarDestination.patients),
                    ),
                    const Spacer(),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.sidebarDivider,
                    ),
                    const SizedBox(height: 20),
                    SidebarItem(
                      icon: const Icon(Icons.settings_outlined),
                      label: 'Settings',
                      isSelected: selected == SidebarDestination.settings,
                      onTap: () => onSelected(SidebarDestination.settings),
                    ),
                    const SizedBox(height: AppConstants.sidebarBottomGap),
                    SidebarItem(
                      icon: const Icon(Icons.help_outline),
                      label: 'Help',
                      isSelected: selected == SidebarDestination.help,
                      onTap: () => onSelected(SidebarDestination.help),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppConstants.sidebarHeaderIndent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const OdfLogoMark(size: 40),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  AppConstants.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.pageTitle.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppConstants.tagline,
            style: AppTextStyles.caption.copyWith(
              fontSize: 13,
              height: 1.35,
              color: AppColors.navyMuted,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
