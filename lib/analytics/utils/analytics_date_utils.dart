import 'package:cloud_firestore/cloud_firestore.dart';

/// Helpers for generating consistent Firestore document keys.
class AnalyticsDateUtils {
  AnalyticsDateUtils._();

  /// Returns `yyyy-MM-dd` for today (or the given [dt]).
  static String getDayKey([DateTime? dt]) {
    final d = dt ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// Returns `yyyy-WNN` (ISO-ish week key) for today (or the given [dt]).
  /// Week 01 starts on the Monday of the week containing Jan 4.
  static String getWeekKey([DateTime? dt]) {
    final d = dt ?? DateTime.now();
    final week = _weekNumber(d).toString().padLeft(2, '0');
    return '${d.year}-W$week';
  }

  /// Simple week-of-year calculation (1-based).
  static int _weekNumber(DateTime date) {
    final startOfYear = DateTime(date.year, 1, 1);
    final diff = date.difference(startOfYear).inDays;
    return (diff / 7).floor() + 1;
  }

  /// Midnight at the start of today (local time) as a [DateTime].
  static DateTime startOfToday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Midnight at the start of today as a Firestore [Timestamp].
  static Timestamp startOfTodayTimestamp() =>
      Timestamp.fromDate(startOfToday());

  /// List of day keys for the last [count] days, oldest first.
  static List<String> lastNDayKeys(int count) {
    return List.generate(
      count,
      (i) => getDayKey(DateTime.now().subtract(Duration(days: count - 1 - i))),
    );
  }

  /// List of week keys for the last [count] weeks, oldest first.
  static List<String> lastNWeekKeys(int count) {
    return List.generate(
      count,
      (i) => getWeekKey(
          DateTime.now().subtract(Duration(days: (count - 1 - i) * 7))),
    );
  }
}
