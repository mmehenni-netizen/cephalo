import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class SidebarItem extends StatefulWidget {
  const SidebarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<SidebarItem> {
  bool _isHovered = false;
  bool _isFocused = false;

  Color get _backgroundColor {
    if (widget.isSelected) {
      return AppColors.sidebarActive;
    }
    if (_isHovered) {
      return AppColors.sidebarHover;
    }
    return Colors.transparent;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      excludeSemantics: true,
      child: SizedBox(
        height: AppConstants.sidebarItemHeight,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: _backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: _isFocused
                ? Border.all(color: AppColors.brandBlue, width: 2)
                : null,
          ),
          child: InkWell(
            onTap: widget.onTap,
            onHover: (isHovered) {
              if (_isHovered != isHovered) {
                setState(() => _isHovered = isHovered);
              }
            },
            onFocusChange: (isFocused) {
              if (_isFocused != isFocused) {
                setState(() => _isFocused = isFocused);
              }
            },
            mouseCursor: SystemMouseCursors.click,
            borderRadius: BorderRadius.circular(16),
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStatePropertyAll<Color?>(
              AppColors.brandBlue.withValues(alpha: 0),
            ),
            excludeFromSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  IconTheme(
                    data: const IconThemeData(color: AppColors.navy, size: 24),
                    child: widget.icon,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.navy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
