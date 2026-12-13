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

/// Логический день с учётом «конца дня» (сдвига полуночи). Если приложение
/// настроено так, что день заканчивается в 04:00, то записи, сделанные
/// ночью с 00:00 до 03:59, относятся к вчерашнему дню. Все экраны считают
/// «сегодня» только через эту функцию (или через todayProvider).
DateTime logicalDayOf(DateTime now, {int shiftMinutes = 0}) {
  final day = dayOf(now);
  if (shiftMinutes <= 0) return day;
  final minutesOfDay = now.hour * 60 + now.minute;
  if (minutesOfDay < shiftMinutes) return addDays(day, -1);
  return day;
}

/// Момент следующей смены логического дня — для таймера todayProvider.
DateTime nextLogicalDayBoundary(DateTime now, {int shiftMinutes = 0}) {
  final hour = shiftMinutes ~/ 60;
  final minute = shiftMinutes % 60;
  final boundary = DateTime(now.year, now.month, now.day, hour, minute);
  if (boundary.isAfter(now)) return boundary;
  return DateTime(now.year, now.month, now.day + 1, hour, minute);
}

/// Разбирает время в формате «Ч:М» / «ЧЧ:ММ»; возвращает (час, минута)
/// или null, если строка не похожа на корректное время суток.
(int, int)? parseTimeText(String? value) {
  if (value == null) return null;
  final match = RegExp(r'^(\d{1,2}):(\d{1,2})$').firstMatch(value.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) return null;
  return (hour, minute);
}

/// Канонический вид времени «ЧЧ:ММ» — для хранения и корректной сортировки.
String formatTimeText(int hour, int minute) {
  final h = hour.toString().padLeft(2, '0');
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m';
}
