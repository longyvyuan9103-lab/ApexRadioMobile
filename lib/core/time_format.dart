/// Formats the hour and the minute of a moment, e.g. 03:25.
///
/// The pages used to repeat the same four lines, and a time that was
/// written in one place could differ from the same time in another.
String formatClockTime(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Formats the year, the month and the day of a moment, e.g. 2026-12-09.
String formatIsoDate(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Formats a number with two characters, e.g. 03.
String formatTwoDigits(int value) => value.toString().padLeft(2, '0');