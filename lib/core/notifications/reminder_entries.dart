import 'dart:convert';

import 'package:life_tracker/core/dates.dart';

/// Одно напоминание записи: за N минут до момента или в точное время дня.
class ReminderEntry {
  const ReminderEntry({this.minutesBefore, this.time});

  /// За сколько минут до момента; null — используется [time].
  final int? minutesBefore;

  /// Точное время дня `HH:MM` (день берётся у записи).
  final String? time;

  bool get isOffset => minutesBefore != null;

  /// null для битых элементов — decodeReminderEntries их пропускает.
  static ReminderEntry? tryFromJson(Map<String, dynamic> json) {
    final minutes = json['minutes'];
    if (minutes is num && minutes >= 0) {
      return ReminderEntry(
        minutesBefore: minutes.toInt().clamp(0, 10080),
      );
    }
    final time = json['time'];
    if (time is String && parseTimeText(time) != null) {
      return ReminderEntry(time: time);
    }
    return null;
  }

  Map<String, dynamic> toJson() => isOffset
      ? {'minutes': minutesBefore}
      : {'time': time};
}

String? encodeReminderEntries(List<ReminderEntry> entries) {
  return jsonEncode([for (final entry in entries) entry.toJson()]);
}

/// Терпимо к мусору: битые элементы пропускаются.
List<ReminderEntry> decodeReminderEntries(String? json) {
  if (json == null || json.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return const [];
    final entries = <ReminderEntry>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final entry = ReminderEntry.tryFromJson(Map<String, dynamic>.from(item));
      if (entry != null) entries.add(entry);
    }
    return entries;
  } catch (_) {
    return const [];
  }
}

/// Список напоминаний из старого одиночного значения (для формы):
/// -1 — напоминаний нет, -2 — «по умолчанию» (стандартное смещение).
List<ReminderEntry> legacyReminderToEntries(
  int reminderMinutes, {
  required int defaultMinutes,
}) {
  if (reminderMinutes == -1) return const [];
  return [
    ReminderEntry(
      minutesBefore: reminderMinutes == -2
          ? defaultMinutes
          : reminderMinutes.clamp(0, 10080),
    ),
  ];
}

/// Момент срабатывания: [moment] — дата+время события/задачи
/// (у записи без времени — утро дня).
DateTime reminderTrigger(ReminderEntry entry, DateTime moment) {
  final offset = entry.minutesBefore;
  if (offset != null) {
    return moment.subtract(Duration(minutes: offset));
  }
  final time = parseTimeText(entry.time) ?? (const (9, 0));
  return DateTime(moment.year, moment.month, moment.day, time.$1, time.$2);
}
