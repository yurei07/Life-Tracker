String dayKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime parseDayKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return DateTime(2000);
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return DateTime(2000);
  final parsed = DateTime(year, month, day);
  final valid =
      parsed.year == year && parsed.month == month && parsed.day == day;
  return valid ? parsed : DateTime(2000);
}

DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime addDays(DateTime date, int days) {
  return DateTime(date.year, date.month, date.day + days);
}

DateTime startOfWeek(DateTime date) => addDays(date, 1 - date.weekday);
