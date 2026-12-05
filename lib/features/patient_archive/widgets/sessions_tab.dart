import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import '../data/patient_session.dart';
import 'sessions_table.dart';

class SessionsTab extends StatefulWidget {
  const SessionsTab({
    super.key,
    required this.sessions,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.highlightedSessionId,
    this.onOpen,
    this.onViewReport,
    this.onCompare,
    this.onStartFirstAnalysis,
  });

  final List<PatientSession> sessions;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final String? highlightedSessionId;
  final ValueChanged<PatientSession>? onOpen;
  final ValueChanged<PatientSession>? onViewReport;
  final void Function(PatientSession a, PatientSession b)? onCompare;
  final VoidCallback? onStartFirstAnalysis;

  @override
  State<SessionsTab> createState() => _SessionsTabState();
}

class _SessionsTabState extends State<SessionsTab> {
  final Set<String> _selected = {};

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id) && _selected.length < 2) _selected.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.errorMessage != null) {
      return ErrorState(
        message: widget.errorMessage!,
        onRetry: widget.onRetry,
      );
    }

    final chosen = widget.sessions.where((s) => _selected.contains(s.id)).toList();
    final canCompare = chosen.length == 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.sessions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(AppConstants.spacingLarge),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Analysis sessions', style: AppTextStyles.sectionTitle),
                      Text(
                        'Select two sessions to compare them or open a draft to resume.',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                if (widget.sessions.length >= 2)
                  Tooltip(
                    message: 'Select two sessions',
                    child: FilledButton.tonal(
                      onPressed: canCompare
                          ? () {
                              if (widget.onCompare != null) {
                                widget.onCompare!(chosen[0], chosen[1]);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Session comparison is coming soon'),
                                  ),
                                );
                              }
                            }
                          : null,
                      child: Text('Compare (${chosen.length}/2)'),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: SessionsTable(
            sessions: widget.sessions,
            selected: _selected,
            highlightedSessionId: widget.highlightedSessionId,
            onToggle: _toggle,
            onOpen: widget.onOpen,
            onViewReport: widget.onViewReport,
            onStartFirstAnalysis: widget.onStartFirstAnalysis,
          ),
        ),
      ],
    );
  }
}
