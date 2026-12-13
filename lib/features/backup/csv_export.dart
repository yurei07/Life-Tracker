/// Табличная сводка по дням для экспорта в CSV: одна строка — один день.
class CsvDayRow {
  const CsvDayRow({
    required this.day,
    this.habitsDone,
    this.habitsDue,
    this.tasksDone,
    this.mood,
    this.energy,
    this.sleepHours,
  });

  final String day;
  final int? habitsDone;
  final int? habitsDue;
  final int? tasksDone;
  final int? mood;
  final int? energy;
  final double? sleepHours;

  List<Object?> get values => [
    day,
    habitsDone,
    habitsDue,
    tasksDone,
    mood,
    energy,
    sleepHours,
  ];
}

const _header = [
  'date',
  'habits_done',
  'habits_due',
  'tasks_done',
  'mood',
  'energy',
  'sleep_hours',
];

/// Собирает CSV с экранированием значений по RFC 4180: поля с запятыми,
/// кавычками или переносами строк оборачиваются в кавычки.
String buildCsvSummary(List<CsvDayRow> rows) {
  final buffer = StringBuffer();
  buffer.writeln(_header.join(','));
  for (final row in rows) {
    buffer.writeln(row.values.map(csvField).join(','));
  }
  return buffer.toString();
}

String csvField(Object? value) {
  if (value == null) return '';
  var text = value is double
      ? value
            .toStringAsFixed(2)
            .replaceAll(RegExp(r'0+$'), '')
            .replaceAll(RegExp(r'\.$'), '')
      : value.toString();
  if (text.contains(',') || text.contains('"') || text.contains('\n')) {
    text = '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
