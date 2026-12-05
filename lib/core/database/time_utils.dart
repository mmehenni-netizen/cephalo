/// Date, time, and query-escaping helpers for local SQLite storage.
class TimeUtils {
  TimeUtils._();

  static String nowUtcIso() => DateTime.now().toUtc().toIso8601String();

  static String todayYmd() => formatYmd(DateTime.now());

  static String formatYmd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatDisplayDate(String ymd) {
    final parsed = parseYmd(ymd);
    if (parsed == null) return ymd;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final d = parsed.day.toString().padLeft(2, '0');
    return '$d ${months[parsed.month - 1]} ${parsed.year}';
  }

  static DateTime? parseIsoUtc(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  static DateTime? parseYmd(String? raw) {
    if (raw == null || !isValidYmd(raw)) return null;
    return DateTime.tryParse(raw);
  }

  static bool isValidYmd(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final parts = value.split('-');
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return false;
    if (month < 1 || month > 12 || day < 1 || day > 31) return false;
    final dt = DateTime(year, month, day);
    return dt.year == year && dt.month == month && dt.day == day;
  }

  /// Escapes `\`, `%`, and `_` for parameterized `LIKE ? ESCAPE '\'` clauses.
  static String escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}
