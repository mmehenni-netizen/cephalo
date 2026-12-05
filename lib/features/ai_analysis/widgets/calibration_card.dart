import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'section_card.dart';

/// Calibration input card for optional mm_per_pixel scaling in Measurements.
class CalibrationCard extends StatefulWidget {
  const CalibrationCard({
    super.key,
    required this.initialValue,
    required this.onChanged,
  });

  final double? initialValue;
  final void Function(double? value, bool hasError) onChanged;

  @override
  State<CalibrationCard> createState() => _CalibrationCardState();
}

class _CalibrationCardState extends State<CalibrationCard> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue == null ? '' : '${widget.initialValue}',
    );
  }

  @override
  void didUpdateWidget(covariant CalibrationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue && _error == null) {
      final formatted = widget.initialValue == null ? '' : '${widget.initialValue}';
      if (_controller.text.trim() != formatted) {
        _controller.text = formatted;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTextChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = null);
      widget.onChanged(null, false);
      return;
    }

    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      setState(() => _error = 'Enter a positive number greater than 0.');
      widget.onChanged(null, true);
      return;
    }

    setState(() => _error = null);
    widget.onChanged(parsed, false);
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.straighten, size: 20, color: AppColors.brandBlue),
              const SizedBox(width: AppConstants.spacingSmall),
              Expanded(
                child: Text(
                  'Scale calibration (optional)',
                  style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSmall),
          Text(
            'Provide millimeters per pixel to convert linear distances to mm. Leave blank to keep linear distances uncalibrated in pixels; angular measurements always display normally.',
            style: AppTextStyles.body.copyWith(color: AppColors.navyMuted),
          ),
          const SizedBox(height: AppConstants.spacingMedium),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: TextField(
              controller: _controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: _handleTextChanged,
              decoration: InputDecoration(
                labelText: 'mm per pixel (e.g. 0.1)',
                hintText: 'Leave blank if uncalibrated',
                errorText: _error,
                suffixText: 'mm/px',
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  borderSide: const BorderSide(color: AppColors.sidebarDivider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  borderSide: const BorderSide(color: AppColors.brandBlue),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  borderSide: const BorderSide(color: AppColors.error),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  borderSide: const BorderSide(color: AppColors.error),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
