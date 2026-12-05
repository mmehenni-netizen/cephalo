import 'dart:math' as math;
import 'dart:typed_data';

/// A 2-D point in image pixels.
class Point2 {
  const Point2(this.x, this.y);

  final double x;
  final double y;

  bool get isFinite => x.isFinite && y.isFinite;

  double distanceTo(Point2 other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  Point2 operator +(Point2 other) => Point2(x + other.x, y + other.y);
  Point2 operator -(Point2 other) => Point2(x - other.x, y - other.y);
  Point2 operator *(double factor) => Point2(x * factor, y * factor);

  @override
  String toString() => 'Point2($x, $y)';
}

/// Geometry helpers mirroring `ceph_landmarks.angles` and `validation`.
class Geometry {
  Geometry._();

  static const double _radToDeg = 180.0 / math.pi;

  /// Python: `np.degrees(np.arctan2(abs(cross), dot))`.
  static double angleThreePoints(Point2 a, Point2 b, Point2 c) {
    final firstX = a.x - b.x;
    final firstY = a.y - b.y;
    final secondX = c.x - b.x;
    final secondY = c.y - b.y;
    final firstNorm = math.sqrt(firstX * firstX + firstY * firstY);
    final secondNorm = math.sqrt(secondX * secondX + secondY * secondY);
    if (firstNorm == 0.0 || secondNorm == 0.0) {
      throw ArgumentError('vertex overlaps another point');
    }
    final dot = firstX * secondX + firstY * secondY;
    final cross = firstX * secondY - firstY * secondX;
    return math.atan2(cross.abs(), dot) * _radToDeg;
  }

  /// Python: `np.degrees(np.arccos(np.clip(cosine, -1.0, 1.0)))`.
  static double angleTwoLines(
    Point2 firstStart,
    Point2 firstEnd,
    Point2 secondStart,
    Point2 secondEnd,
  ) {
    final firstX = firstEnd.x - firstStart.x;
    final firstY = firstEnd.y - firstStart.y;
    final secondX = secondEnd.x - secondStart.x;
    final secondY = secondEnd.y - secondStart.y;
    final firstNorm = math.sqrt(firstX * firstX + firstY * firstY);
    final secondNorm = math.sqrt(secondX * secondX + secondY * secondY);
    if (firstNorm == 0.0 || secondNorm == 0.0) {
      throw ArgumentError('line endpoints coincide');
    }
    final denominator = firstNorm * secondNorm;
    final cosine = (firstX * secondX + firstY * secondY) / denominator;
    return math.acos(cosine.clamp(-1.0, 1.0).toDouble()) * _radToDeg;
  }

  /// Mirrors `validation._facing_sign`: +1 when A/Pog is to the right of N.
  static double facingSign(
    List<Point2> landmarks,
    Map<String, int> index, [
    Set<String> missingNotes = const <String>{},
  ]) {
    const names = <String>['N', 'A', 'Pog'];
    if (names.any(missingNotes.contains)) return 1.0;

    final positions = <String, int?>{};
    for (final name in names) {
      final value = index[name];
      if (value == null || value < 0 || value >= landmarks.length) {
        return 1.0;
      }
      positions[name] = value;
    }

    final n = landmarks[positions['N']!];
    if (!n.isFinite) return 1.0;
    for (final name in const <String>['A', 'Pog']) {
      final point = landmarks[positions[name]!];
      if (point.isFinite && (point.x - n.x).abs() > 1e-9) {
        return point.x > n.x ? 1.0 : -1.0;
      }
    }
    return 1.0;
  }

  static Point2 canonicalize(Point2 point, double facingSign) {
    if (facingSign >= 0) return point;
    return Point2(-point.x, point.y);
  }

  /// Python `round(value, 1)` with exact binary half-to-even semantics.
  ///
  /// Dart's `toStringAsFixed`/`round` use different tie rules, so this is
  /// implemented from the IEEE-754 bits to match Python exactly.
  static double roundOne(double value) {
    if (!value.isFinite) {
      throw ArgumentError('Cannot round a non-finite value');
    }
    if (value == 0.0) return value;

    final negative = value < 0.0;
    final absolute = value.abs();
    final data = ByteData(8)..setFloat64(0, absolute, Endian.host);
    final bits = data.getUint64(0, Endian.host);
    final exponentBits = (bits >> 52) & 0x7FF;
    final fraction = bits & 0xFFFFFFFFFFFFF;

    int mantissa;
    int exponent;
    if (exponentBits == 0) {
      if (fraction == 0) return value;
      mantissa = fraction;
      exponent = -1074;
    } else {
      mantissa = (1 << 52) | fraction;
      exponent = exponentBits - 1075;
    }

    // value = mantissa * 2^exponent. Round(value * 10) to an integer.
    var numerator = BigInt.from(mantissa) * BigInt.from(10);
    var denominator = BigInt.one;
    if (exponent >= 0) {
      numerator = numerator << exponent;
    } else {
      denominator = BigInt.one << (-exponent);
    }

    var quotient = numerator ~/ denominator;
    final remainder = numerator % denominator;
    final twiceRemainder = remainder * BigInt.two;
    if (twiceRemainder > denominator ||
        (twiceRemainder == denominator && quotient.isOdd)) {
      quotient += BigInt.one;
    }

    final rounded = quotient.toDouble() / 10.0;
    return negative ? -rounded : rounded;
  }

  /// Python `f"{value:g}"` for the integer-like bounds used by the config.
  static String formatG(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }
}
