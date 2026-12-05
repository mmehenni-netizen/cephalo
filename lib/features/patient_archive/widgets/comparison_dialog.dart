import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/patient_session.dart';
import '../data/comparison_service.dart';
import 'package:odf_ai/features/ai_analysis/data/dart_rag_agent.dart';

Future<void> showComparisonDialog(
  BuildContext context,
  PatientSession first,
  PatientSession second,
  Future<Map<String, dynamic>> Function(PatientSession, PatientSession) compare,
) async {
  await showDialog<void>(
    context: context,
    builder: (_) =>
        _ComparisonDialog(first: first, second: second, compare: compare),
  );
}

class _ComparisonDialog extends StatefulWidget {
  const _ComparisonDialog({
    required this.first,
    required this.second,
    required this.compare,
  });
  final PatientSession first;
  final PatientSession second;
  final Future<Map<String, dynamic>> Function(PatientSession, PatientSession)
  compare;
  @override
  State<_ComparisonDialog> createState() => _ComparisonDialogState();
}

class _ComparisonDialogState extends State<_ComparisonDialog> {
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.compare(widget.first, widget.second);
      if (mounted) setState(() => _result = result);
    } on ComparisonException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Session comparison',
        style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
      ),
      content: SizedBox(width: 820, child: _body()),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _body() {
    if (_error != null)
      return Text(_error!, style: const TextStyle(color: AppColors.error));
    final result = _result;
    if (result == null)
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    final summary =
        (result['summary'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final angles =
        (result['angle_comparison'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final comparisons = (angles['comparisons'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final landmarks = (result['landmarks'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final ragSummary = const DartRagAgent().summarizeComparison(result);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.first.sessionDate}  →  ${widget.second.sessionDate}',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppConstants.spacingMedium),
          Wrap(
            spacing: AppConstants.spacingSmall,
            runSpacing: AppConstants.spacingSmall,
            children: [
              _metric(
                'Mean movement',
                _value(
                  summary['mean_displacement_mm'],
                  summary['mean_displacement_px'],
                ),
              ),
              _metric(
                'Maximum movement',
                _value(
                  summary['max_displacement_mm'],
                  summary['max_displacement_px'],
                ),
              ),
              _metric(
                'Significant points',
                '${summary['significant_count'] ?? 0}',
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLarge),
          Container(
            padding: const EdgeInsets.all(AppConstants.spacingMedium),
            decoration: BoxDecoration(
              color: AppColors.sidebarActive,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            ),
            child: Text(ragSummary, style: AppTextStyles.body),
          ),
          const SizedBox(height: AppConstants.spacingLarge),
          Text(
            'Angle changes',
            style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
          ),
          const SizedBox(height: AppConstants.spacingSmall),
          if (comparisons.isNotEmpty)
            SizedBox(
              height: 260,
              child: _AngleComparisonChart(comparisons: comparisons),
            ),
          if (comparisons.isEmpty)
            const Text('No angle comparison was returned.')
          else
            ...comparisons.map(
              (item) => ListTile(
                dense: true,
                title: Text(
                  '${item['angle']}: ${item['session1_deg']}° → ${item['session2_deg']}°',
                ),
                trailing: Text(
                  '${item['delta_deg']}°',
                  style: TextStyle(
                    color: item['significant'] == true
                        ? AppColors.error
                        : AppColors.navy,
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppConstants.spacingLarge),
          Text(
            'Point-to-point distances',
            style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
          ),
          if (landmarks.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('No landmark distances were returned.'),
            )
          else
            ...landmarks.map(
              (item) => ListTile(
                dense: true,
                title: Text(
                  '${item['name']?.toString() ?? 'Landmark'}${item['significant'] == true ? ' - above threshold' : ''}',
                ),
                subtitle: Text(
                  'dx ${_number(item['delta_x_px'])} px · dy ${_number(item['delta_y_px'])} px',
                ),
                trailing: Text(
                  _value(item['distance_mm'], item['distance_px']),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) => Container(
    padding: const EdgeInsets.all(AppConstants.spacingMedium),
    decoration: BoxDecoration(
      color: AppColors.sidebarActive,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        Text(
          value,
          style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
        ),
      ],
    ),
  );

  String _value(dynamic mm, dynamic px) {
    if (mm is num) return '${mm.toStringAsFixed(2)} mm';
    if (px is num) return '${px.toStringAsFixed(2)} px';
    return '—';
  }

  String _number(dynamic value) =>
      value is num ? value.toStringAsFixed(2) : '—';
}

class _AngleComparisonChart extends StatelessWidget {
  const _AngleComparisonChart({required this.comparisons});
  final List<Map> comparisons;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _AngleComparisonPainter(comparisons),
    child: const SizedBox.expand(),
  );
}

class _AngleComparisonPainter extends CustomPainter {
  _AngleComparisonPainter(this.comparisons);
  final List<Map> comparisons;

  @override
  void paint(Canvas canvas, Size size) {
    final textStyle = const TextStyle(fontSize: 11, color: AppColors.navy);
    final maxValue = comparisons.fold<double>(0, (max, item) {
      final a = (item['session1_deg'] as num?)?.toDouble() ?? 0;
      final b = (item['session2_deg'] as num?)?.toDouble() ?? 0;
      return [max, a.abs(), b.abs()].reduce((x, y) => x > y ? x : y);
    });
    final chartLeft = 56.0;
    final chartRight = size.width - 10;
    final chartWidth = chartRight - chartLeft;
    final rowHeight = size.height / comparisons.length;
    final scale = maxValue == 0 ? 1.0 : chartWidth / maxValue;
    final axis = Paint()
      ..color = AppColors.sidebarDivider
      ..strokeWidth = 1;
    canvas.drawLine(Offset(chartLeft, 0), Offset(chartLeft, size.height), axis);
    for (var i = 0; i < comparisons.length; i++) {
      final item = comparisons[i];
      final y = i * rowHeight + rowHeight * 0.28;
      final first = (item['session1_deg'] as num?)?.toDouble() ?? 0;
      final second = (item['session2_deg'] as num?)?.toDouble() ?? 0;
      final delta = (item['delta_deg'] as num?)?.toDouble();
      _drawText(
        canvas,
        item['angle']?.toString() ?? 'Angle',
        Offset(0, y),
        textStyle,
      );
      final firstPaint = Paint()..color = AppColors.brandBlue;
      final secondPaint = Paint()..color = AppColors.navyMuted;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(chartLeft, y, first * scale, 8),
          const Radius.circular(4),
        ),
        firstPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(chartLeft, y + 11, second * scale, 8),
          const Radius.circular(4),
        ),
        secondPaint,
      );
      _drawText(
        canvas,
        '${first.toStringAsFixed(1)}°',
        Offset(chartLeft + first * scale + 4, y - 2),
        textStyle,
      );
      _drawText(
        canvas,
        '${second.toStringAsFixed(1)}°',
        Offset(chartLeft + second * scale + 4, y + 9),
        textStyle,
      );
      if (delta != null)
        _drawText(
          canvas,
          'Δ ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)}°',
          Offset(chartLeft, y + 23),
          textStyle,
        );
    }
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _AngleComparisonPainter oldDelegate) =>
      oldDelegate.comparisons != comparisons;
}
