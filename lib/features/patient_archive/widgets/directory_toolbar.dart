import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

class DirectoryToolbar extends StatefulWidget {
  const DirectoryToolbar({
    super.key,
    required this.count,
    required this.query,
    required this.onSearch,
  });

  final int count;
  final String query;
  final ValueChanged<String> onSearch;

  @override
  State<DirectoryToolbar> createState() => _DirectoryToolbarState();
}

class _DirectoryToolbarState extends State<DirectoryToolbar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant DirectoryToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) {
      _controller.text = widget.query;
      _controller.selection = TextSelection.collapsed(offset: widget.query.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          borderSide: BorderSide(color: color),
        );

    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Patient directory',
                  style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                ),
              ),
              Chip(
                label: Text(
                  widget.count == 1 ? '1 patient' : '${widget.count} patients',
                  style: AppTextStyles.caption,
                ),
                backgroundColor: AppColors.sidebarHover,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Find and open a patient record to continue.', style: AppTextStyles.body),
          const SizedBox(height: AppConstants.spacingMedium),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: TextField(
              controller: _controller,
              onChanged: widget.onSearch,
              decoration: InputDecoration(
                hintText: 'Search by name or patient ID',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: widget.query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _controller.clear();
                          widget.onSearch('');
                        },
                      )
                    : null,
                enabledBorder: border(AppColors.sidebarDivider),
                focusedBorder: border(AppColors.brandBlue),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
