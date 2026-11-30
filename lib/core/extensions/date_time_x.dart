/// Date helpers used by entities and the UI. Pure Dart (no Flutter).
extension DateTimeX on DateTime {
  /// Midnight at the start of this day (local time).
  DateTime get startOfDay => DateTime(year, month, day);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
