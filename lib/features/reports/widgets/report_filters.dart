import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';

typedef PatientFilterOption = ({String id, String name});

class ReportFilters extends StatefulWidget {
  const ReportFilters({
    super.key,
    required this.patients,
    required this.patientId,
    required this.newestFirst,
    required this.showDemoReports,
    required this.onSearch,
    required this.onPatient,
    required this.onSort,
    required this.onToggleDemo,
  });

  final List<PatientFilterOption> patients;
  final String? patientId;
  final bool newestFirst;
  final bool showDemoReports;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onPatient;
  final ValueChanged<bool> onSort;
  final ValueChanged<bool> onToggleDemo;

  @override
  State<ReportFilters> createState() => _ReportFiltersState();
}

class _ReportFiltersState extends State<ReportFilters> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  InputDecoration _decoration({String? hint, Widget? icon, Widget? suffixIcon}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon,
      suffixIcon: suffixIcon,
      isDense: true,
      enabledBorder: border(AppColors.sidebarDivider),
      focusedBorder: border(AppColors.brandBlue),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppConstants.spacingSmall);
    final hasSelected = widget.patients.any((p) => p.id == widget.patientId);
    final selectedPatient = hasSelected ? widget.patientId : null;

    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (v) {
              setState(() {});
              widget.onSearch(v);
            },
            decoration: _decoration(
              hint: 'Search reports',
              icon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                        widget.onSearch('');
                      },
                    )
                  : null,
            ),
          ),
          gap,
          DropdownButtonFormField<String?>(
            key: ValueKey('patient_${selectedPatient ?? 'all'}'),
            initialValue: selectedPatient,
            isExpanded: true,
            decoration: _decoration(),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('All patients', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              for (final option in widget.patients)
                DropdownMenuItem(
                  value: option.id,
                  child: Text(option.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: widget.onPatient,
          ),
          gap,
          DropdownButtonFormField<bool>(
            initialValue: widget.newestFirst,
            isExpanded: true,
            decoration: _decoration(),
            items: const [
              DropdownMenuItem(
                value: true,
                child: Text('Newest first', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem(
                value: false,
                child: Text('Oldest first', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
            onChanged: (v) => widget.onSort(v ?? true),
          ),
          gap,
          Row(
            children: [
              Expanded(
                child: Text(
                  'Show demo reports',
                  style: AppTextStyles.caption.copyWith(color: AppColors.navy),
                ),
              ),
              Switch(
                value: widget.showDemoReports,
                activeThumbColor: AppColors.brandBlue,
                onChanged: widget.onToggleDemo,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
