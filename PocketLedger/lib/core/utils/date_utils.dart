import 'package:intl/intl.dart';

/// Date formatting and range calculation helpers used across dashboards and reports.
class AppDateUtils {
  AppDateUtils._();

  static final DateFormat _shortDate = DateFormat('d MMM yyyy');
  static final DateFormat _dayMonth = DateFormat('d MMM');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _shortMonth = DateFormat('MMM');
  static final DateFormat _monthKeyFormat = DateFormat('yyyy-MM');
  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');

  static String formatShort(DateTime date) => _shortDate.format(date);
  static String formatDayMonth(DateTime date) => _dayMonth.format(date);
  static String formatMonthYear(DateTime date) => _monthYear.format(date);
  static String formatShortMonth(DateTime date) => _shortMonth.format(date);
  static String formatIso(DateTime date) => _isoDate.format(date);
  static String toMonthKey(DateTime date) => _monthKeyFormat.format(date);

  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  static DateTime endOfMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0, 23, 59, 59, 999);

  static DateTime startOfWeek(DateTime date) {
    final normalized = startOfDay(date);
    final diff = normalized.weekday - DateTime.monday;
    return normalized.subtract(Duration(days: diff));
  }

  static DateTime endOfWeek(DateTime date) =>
      endOfDay(startOfWeek(date).add(const Duration(days: 6)));

  static DateTime startOfYear(DateTime date) => DateTime(date.year, 1, 1);

  static DateTime endOfYear(DateTime date) =>
      DateTime(date.year, 12, 31, 23, 59, 59, 999);

  static DateTime monthFromKey(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return startOfMonth(DateTime.now());
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    return DateTime(year, month, 1);
  }

  static bool isInRange(DateTime value, DateTime start, DateTime end) {
    final s = startOfDay(start);
    final e = endOfDay(end);
    return !value.isBefore(s) && !value.isAfter(e);
  }

  static String formatRange(DateTime start, DateTime end) {
    final sameYear = start.year == end.year;
    final sameMonth = sameYear && start.month == end.month;
    if (sameMonth && start.day == end.day) {
      return formatShort(start);
    }
    if (sameMonth &&
        start.day == 1 &&
        end.day == endOfMonth(start).day) {
      return formatMonthYear(start);
    }
    if (sameYear) {
      return '${formatDayMonth(start)} – ${formatShort(end)}';
    }
    return '${formatShort(start)} – ${formatShort(end)}';
  }
}
