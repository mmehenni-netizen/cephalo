/// Error raised by the fully local desktop comparison flow.
class ComparisonException implements Exception {
  const ComparisonException(this.message);

  final String message;

  @override
  String toString() => message;
}
