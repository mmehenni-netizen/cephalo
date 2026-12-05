import 'package:flutter/material.dart';
import 'package:odf_ai/features/patient_archive/data/patient_session.dart';

class Measurement {
  const Measurement({
    required this.icon,
    required this.label,
    required this.value,
    this.code = '',
    this.unit = '',
    this.pixelValue,
    this.isLinear = false,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String code;
  final String unit;
  final double? pixelValue;
  final bool isLinear;
  final String? detail;

  String displayValue(double? mmPerPixel) {
    if (!isLinear) return value;
    final px = pixelValue;
    if (mmPerPixel == null || px == null) {
      return 'uncalibrated (pixels)';
    }
    return '${(px * mmPerPixel).toStringAsFixed(1)} mm';
  }

  MeasurementRecord? toMeasurementRecord(String sessionId, double? mmPerPixel) {
    final safeCode = code.isNotEmpty
        ? code
        : label.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), '_');
    if (!isLinear) {
      if (value.toLowerCase() == 'unavailable') {
        return MeasurementRecord(
          sessionId: sessionId,
          code: safeCode,
          label: '$label (Unavailable)',
          value: 0,
          // SQLite permits only known measurement units. The label carries
          // the unavailable state; the zero value is never displayed.
          unit: 'deg',
        );
      }
      final match = RegExp(r'[-+]?\d+(?:\.\d+)?').firstMatch(value);
      final parsed = match == null ? null : double.tryParse(match.group(0)!);
      if (parsed == null) return null;
      return MeasurementRecord(
        sessionId: sessionId,
        code: safeCode,
        label: label,
        value: parsed,
        unit: unit.isEmpty ? 'deg' : unit,
      );
    }
    final px = pixelValue;
    if (px == null) return null;
    if (mmPerPixel == null) {
      return MeasurementRecord(
        sessionId: sessionId,
        code: safeCode,
        label: label,
        value: px,
        unit: 'px',
      );
    }
    return MeasurementRecord(
      sessionId: sessionId,
      code: safeCode,
      label: label,
      value: px * mmPerPixel,
      unit: 'mm',
    );
  }
}

class AnalysisData {
  const AnalysisData({
    required this.imageAsset,
    required this.landmarks,
    required this.summary,
    required this.measurements,
    required this.findings,
  });

  static const AnalysisData sample = AnalysisData(
    imageAsset: 'assets/images/radiograph.png',
    landmarks: [
      Offset(0.42, 0.38),
      Offset(0.50, 0.42),
      Offset(0.55, 0.50),
      Offset(0.45, 0.55),
      Offset(0.40, 0.50),
      Offset(0.35, 0.44),
    ],
    summary:
        'Demo summary. Sample cephalometric positions only; requires professional review.',
    measurements: [
      Measurement(
        icon: Icons.architecture,
        code: 'SNA',
        label: 'SNA Angle',
        value: '82.0 deg',
        unit: 'deg',
      ),
      Measurement(
        icon: Icons.architecture,
        code: 'SNB',
        label: 'SNB Angle',
        value: '79.5 deg',
        unit: 'deg',
      ),
      Measurement(
        icon: Icons.architecture,
        code: 'ANB',
        label: 'ANB Angle',
        value: '2.5 deg',
        unit: 'deg',
      ),
      Measurement(
        icon: Icons.straighten,
        code: 'OVERJET',
        label: 'Overjet',
        value: '48.0 px',
        unit: 'mm',
        pixelValue: 48.0,
        isLinear: true,
      ),
      Measurement(
        icon: Icons.straighten,
        code: 'WITS',
        label: 'Wits Appraisal',
        value: '22.0 px',
        unit: 'mm',
        pixelValue: 22.0,
        isLinear: true,
      ),
    ],
    findings: [
      'Demo finding: Sample landmarks only. Requires professional review.',
      'Demo finding: Calibrate mm/pixel for linear measurements.',
    ],
  );

  final String imageAsset;
  final List<Offset> landmarks;
  final String summary;
  final List<Measurement> measurements;
  final List<String> findings;
}
