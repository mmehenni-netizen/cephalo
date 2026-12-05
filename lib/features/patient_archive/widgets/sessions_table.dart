import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/empty_state.dart';
import '../data/patient_session.dart';

class SessionsTable extends StatelessWidget {
  const SessionsTable({
    super.key,
    required this.sessions,
    required this.selected,
    required this.onToggle,
    this.highlightedSessionId,
    this.onOpen,
    this.onViewReport,
    this.onStartFirstAnalysis,
  });

  final List<PatientSession> sessions;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final String? highlightedSessionId;
  final ValueChanged<PatientSession>? onOpen;
  final ValueChanged<PatientSession>? onViewReport;
  final VoidCallback? onStartFirstAnalysis;

  Widget _line(List<Widget> cells, {bool header = false, bool highlighted = false}) {
    return Container(
      height: header ? 52 : 68,
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingLarge),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.sidebarActive
            : header
                ? AppColors.sidebarHover
                : null,
        border: const Border(bottom: BorderSide(color: AppColors.sidebarDivider)),
      ),
      child: DefaultTextStyle(
        style: header
            ? AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)
            : AppTextStyles.body,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: Row(
          children: [
            for (final cell in cells)
              Expanded(child: Align(alignment: Alignment.centerLeft, child: cell)),
          ],
        ),
      ),
    );
  }

  Widget _row(PatientSession s) {
    final isFinal = s.status == SessionStatus.finalized;
    final isHighlighted = s.id == highlightedSessionId;

    return _line(
      highlighted: isHighlighted,
      [
        Checkbox(
          value: selected.contains(s.id),
          activeColor: AppColors.brandBlue,
          onChanged: selected.length == 2 && !selected.contains(s.id)
              ? null
              : (_) => onToggle(s.id),
        ),
        Text(
          s.sessionDate,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Text(s.displayImageName, maxLines: 1, overflow: TextOverflow.ellipsis),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingSmall, vertical: 2),
          decoration: BoxDecoration(
            color: isFinal ? AppColors.sidebarActive : AppColors.sidebarHover,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          ),
          child: Text(
            s.status.label,
            style: AppTextStyles.caption.copyWith(
              color: isFinal ? AppColors.brandBlue : AppColors.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        isFinal
            ? Tooltip(
                message: onViewReport == null ? 'Report view unavailable' : 'Open report in Reports',
                child: TextButton(
                  onPressed: onViewReport == null ? null : () => onViewReport!(s),
                  child: const Text('View report'),
                ),
              )
            : const Text('—'),
        Tooltip(
          message: onOpen == null
              ? 'Action unavailable'
              : isFinal
                  ? 'Open linked report'
                  : 'Resume draft analysis',
          child: OutlinedButton(
            onPressed: onOpen == null ? null : () => onOpen!(s),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              ),
            ),
            child: Text(isFinal ? 'Open' : 'Resume'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return EmptyState(
        icon: Icons.science_outlined,
        title: 'No sessions yet',
        message: 'Start a cephalometric analysis session to detect landmarks and save a report.',
        actionLabel: 'Start first analysis',
        actionIcon: Icons.auto_awesome_outlined,
        onAction: onStartFirstAnalysis,
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final table = SizedBox(
          width: box.maxWidth < 760 ? 760 : box.maxWidth,
          height: box.maxHeight < 160 ? 160 : box.maxHeight,
          child: Column(
            children: [
              _line(header: true, const [
                Text('Compare'),
                Text('Session Date'),
                Text('Radiograph'),
                Text('Status'),
                Text('Report'),
                Text('Actions'),
              ]),
              Expanded(
                child: ListView(children: [for (final s in sessions) _row(s)]),
              ),
            ],
          ),
        );

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: box.maxHeight < 160 ? SingleChildScrollView(child: table) : table,
        );
      },
    );
  }
}
