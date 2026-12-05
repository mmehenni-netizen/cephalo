class Landmark {
  const Landmark({required this.name, required this.x, required this.y});

  final String name;
  final double x;
  final double y;
}

class AnalysisModel {
  const AnalysisModel({
    required this.id,
    required this.imagePath,
    required this.landmarks,
    required this.reportText,
    required this.createdAt,
  });

  final String id;
  final String imagePath;
  final List<Landmark> landmarks;
  final String reportText;
  final DateTime createdAt;
}
