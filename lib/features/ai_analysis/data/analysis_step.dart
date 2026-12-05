enum AnalysisStep {
  patient('Patient'),
  upload('Upload'),
  reviewLandmarks('Review landmarks'),
  measurements('Measurements'),
  report('Report');

  const AnalysisStep(this.label);
  final String label;
}
