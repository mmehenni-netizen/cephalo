import 'dart:convert';

/// Offline deterministic analysis narrative. It only interprets supplied
/// measurements; it does not invent values or call a remote service.
class DartRagAgent {
  const DartRagAgent();

  String summarize(Map<String, dynamic> analysis) {
    final values =
        (analysis['angles'] as Map?)?.cast<String, dynamic>() ?? const {};
    final angles = values.entries
        .where((entry) => entry.value is num)
        .map(
          (entry) =>
              '${entry.key}: ${(entry.value as num).toStringAsFixed(1)} deg',
        )
        .join(' · ');
    final warnings = (analysis['warnings'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) =>
              '${item['angle'] ?? 'Angle'}: ${item['reason'] ?? 'geometry warning'}',
        )
        .toList();
    final ranges =
        (analysis['normal_ranges'] as Map?)?.cast<String, dynamic>() ??
        const {};
    final outside = <String>[];
    for (final entry in values.entries) {
      final value = (entry.value as num?)?.toDouble();
      final range = (ranges[entry.key] as List?)?.whereType<num>().toList();
      if (value != null &&
          range != null &&
          range.length >= 2 &&
          (value < range[0] || value > range[1])) {
        outside.add(
          '${entry.key} (${value.toStringAsFixed(1)} deg; reference ${range[0]}–${range[1]} deg)',
        );
      }
    }
    final unavailable = values.entries
        .where((entry) => entry.value == null)
        .map((entry) => entry.key)
        .toList();
    final formulas =
        (analysis['formulas'] as Map?)?.cast<String, dynamic>() ?? const {};
    final inputs =
        (analysis['inputs'] as Map?)?.cast<String, dynamic>() ?? const {};
    final equationDetails = values.entries.map((entry) {
      final formula = formulas[entry.key]?.toString() ?? 'equation unavailable';
      final points =
          (inputs[entry.key] as List?)?.join(', ') ?? 'not available';
      return '${entry.key}: $formula; landmarks: $points';
    }).toList();
    final calibration = (analysis['calibration'] as Map?)?['warning']
        ?.toString();
    return <String>[
      'Automated cephalometric angle analysis summary.',
      if (angles.isNotEmpty) 'Calculated angles: $angles.',
      'Angle coverage: ${values.length - unavailable.length}/${values.length} configured angles available.',
      if (outside.isNotEmpty) 'Reference-range review: ${outside.join('; ')}.',
      if (unavailable.isNotEmpty)
        'Unavailable angle geometry: ${unavailable.join(', ')}.',
      if (equationDetails.isNotEmpty)
        'Equation audit: ${equationDetails.join(' | ')}.',
      if (warnings.isNotEmpty) 'Geometry checks: ${warnings.join(' ; ')}.',
      if (calibration != null && calibration.isNotEmpty) calibration,
      'These automated measurements require professional verification.',
    ].join('\n');
  }

  String summarizeComparison(Map<String, dynamic> comparison) {
    final summary =
        (comparison['summary'] as Map?)?.cast<String, dynamic>() ?? const {};
    final comparisons =
        (comparison['angle_comparison'] as Map?)?['comparisons'];
    final angleText = comparisons is List
        ? comparisons
              .whereType<Map>()
              .map((item) {
                final delta = (item['delta_deg'] as num?)?.toDouble();
                return '${item['angle']}: ${item['session1_deg']} deg -> ${item['session2_deg']} deg (${delta?.toStringAsFixed(1) ?? 'n/a'} deg)';
              })
              .join(' · ')
        : '';
    return <String>[
      'Longitudinal comparison of the current session against the previous session.',
      'Mean point displacement: ${_distance(summary, 'mean_displacement_mm', 'mean_displacement_px')}.',
      'Maximum point displacement: ${_distance(summary, 'max_displacement_mm', 'max_displacement_px')}.',
      'Points above threshold: ${summary['significant_count'] ?? 0}.',
      if (angleText.isNotEmpty) 'Angle changes: $angleText.',
    ].join('\n');
  }

  String _distance(Map<String, dynamic> summary, String mmKey, String pxKey) {
    final mm = (summary[mmKey] as num?)?.toDouble();
    if (mm != null) return '${mm.toStringAsFixed(2)} mm';
    final px = (summary[pxKey] as num?)?.toDouble();
    return px == null ? 'not available' : '${px.toStringAsFixed(2)} px';
  }

  String encode(Map<String, dynamic> value) => jsonEncode(value);
}
