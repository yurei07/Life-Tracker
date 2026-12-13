import 'package:life_tracker/core/dates.dart';

/// Как повторяется напоминание у задачи или события.
enum ReminderRepeat { once, daily, weekdays, weekends, days, interval }

/// Правило напоминания: за сколько минут и с каким повтором.
class ReminderRule {
  const ReminderRule({
    required this.minutesBefore,
    this.repeat = ReminderRepeat.once,
    this.weekdayMask = 0,
    this.intervalMinutes = 0,
  });

  /// -1 — напоминание выключено; -2 — «по умолчанию» (утро дня задачи);
  /// >= 0 — за столько минут до момента.
  final int minutesBefore;
  final ReminderRepeat repeat;

  /// Маска дней недели для [ReminderRepeat.days]: 1 = Пн, 2 = Вт, … 64 = Вс.
  final int weekdayMask;

  /// Интервал в минутах для [ReminderRepeat.interval].
  final int intervalMinutes;

  bool get enabled => minutesBefore != -1;
}

/// Тихие часы («Не беспокоить»): уведомления не показываются с [fromMinutes]
/// до [toMinutes] (интервал может переходить через полночь).
class QuietHours {
  const QuietHours({
    this.enabled = false,
    this.fromMinutes = 22 * 60,
    this.toMinutes = 8 * 60,
  });

  final bool enabled;
  final int fromMinutes;
  final int toMinutes;
}

/// Разбирает строку повтора из БД: 'once' | 'daily' | 'weekdays' |
/// 'weekends' | 'days:31' | 'interval:90'.
ReminderRepeat parseReminderRepeat(String? raw) {
  final value = raw?.trim().toLowerCase() ?? '';
  if (value.isEmpty || value == 'once') return ReminderRepeat.once;
  if (value == 'daily') return ReminderRepeat.daily;
  if (value == 'weekdays') return ReminderRepeat.weekdays;
  if (value == 'weekends') return ReminderRepeat.weekends;
  if (value.startsWith('days:')) return ReminderRepeat.days;
  if (value.startsWith('interval:')) return ReminderRepeat.interval;
  return ReminderRepeat.once;
}

/// Собирает строку повтора для БД.
String reminderRepeatToRaw(
  ReminderRepeat repeat, {
  int weekdayMask = 0,
  int intervalMinutes = 0,
}) {
  return switch (repeat) {
    ReminderRepeat.once => 'once',
    ReminderRepeat.daily => 'daily',
    ReminderRepeat.weekdays => 'weekdays',
    ReminderRepeat.weekends => 'weekends',
    ReminderRepeat.days => 'days:${weekdayMask & 0x7f}',
    ReminderRepeat.interval => 'interval:${intervalMinutes.clamp(5, 1440)}',
  };
}

bool _repeatAllowsDay(ReminderRule rule, DateTime day) {
  return switch (rule.repeat) {
    ReminderRepeat.once ||
    ReminderRepeat.daily => true,
    ReminderRepeat.weekdays => day.weekday <= DateTime.friday,
    ReminderRepeat.weekends => day.weekday >= DateTime.saturday,
    ReminderRepeat.days =>
      ((rule.weekdayMask >> (day.weekday - 1)) & 1) == 1 && rule.weekdayMask != 0,
    ReminderRepeat.interval => true,
  };
}

/// Попадает ли минута суток в тихие часы. Интервал 23:00–07:00 переходит
/// через полночь и корректно обрабатывается.
bool isInQuietHours(int minuteOfDay, QuietHours quiet) {
  if (!quiet.enabled) return false;
  final from = quiet.fromMinutes;
  final to = quiet.toMinutes;
  if (from == to) return false;
  if (from < to) return minuteOfDay >= from && minuteOfDay < to;
  return minuteOfDay >= from || minuteOfDay < to;
}

/// Сдвигает момент времени из тихих часов на их конец: уведомление
/// придёт в [QuietHours.toMinutes] того же или следующего дня.
DateTime applyQuietHours(DateTime at, QuietHours quiet) {
  if (!isInQuietHours(at.hour * 60 + at.minute, quiet)) return at;
  final end = DateTime(
    at.year,
    at.month,
    at.day,
    quiet.toMinutes ~/ 60,
    quiet.toMinutes % 60,
  );
  if (!end.isAfter(at)) {
    return DateTime(end.year, end.month, end.day + 1, end.hour, end.minute);
  }
  return end;
}

DateTime _atTimeOfDay(DateTime base, DateTime moment) {
  return DateTime(
    base.year,
    base.month,
    base.day,
    moment.hour,
    moment.minute,
  );
}

/// Ближайшие моменты напоминаний по правилу относительно якорного момента
/// (дата+время задачи или события). Для разового напоминания — один момент
/// в прошлом не возвращается. Повторяющиеся правила отдают до
/// [maxOccurrences] будущих моментов: планировщик обновляет их при каждом
/// запуске приложения и изменении данных.
List<DateTime> nextReminderTimes({
  required ReminderRule rule,
  required DateTime anchor,
  required DateTime from,
  int maxOccurrences = 6,
  Duration minLead = const Duration(minutes: 1),
}) {
  if (!rule.enabled) return const [];
  final offset = rule.minutesBefore <= 0 ? 0 : rule.minutesBefore;
  final first = anchor.subtract(Duration(minutes: offset));
  final threshold = from.add(minLead);

  if (rule.repeat == ReminderRepeat.once) {
    if (first.isBefore(threshold)) return const [];
    return [first];
  }

  if (rule.repeat == ReminderRepeat.interval) {
    final step = Duration(minutes: rule.intervalMinutes.clamp(5, 1440));
    var candidate = first;
    if (candidate.isBefore(threshold)) {
      final steps =
          (threshold.difference(candidate).inMinutes / step.inMinutes).ceil();
      candidate = candidate.add(step * steps);
    }
    return [
      for (var i = 0; i < maxOccurrences; i++) candidate.add(step * i),
    ];
  }

  // Дневные повторы: идём по дням от якоря, время суток сохраняем.
  final result = <DateTime>[];
  var day = DateTime(first.year, first.month, first.day);
  for (var i = 0; i < 60 && result.length < maxOccurrences; i++) {
    final candidate = _atTimeOfDay(day, first);
    if (candidate.isAfter(threshold) && _repeatAllowsDay(rule, candidate)) {
      result.add(candidate);
    }
    day = addDays(day, 1);
  }
  return result;
}
