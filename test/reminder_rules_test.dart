import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/notifications/reminder_rules.dart';

void main() {
  final anchor = DateTime(2026, 12, 14, 18, 0); // понедельник
  final from = DateTime(2026, 12, 12, 10, 0); // суббота

  test('разовое напоминание: один момент, прошлое отбрасывается', () {
    final future = nextReminderTimes(
      rule: const ReminderRule(minutesBefore: 30),
      anchor: anchor,
      from: from,
    );
    expect(future, [DateTime(2026, 12, 14, 17, 30)]);

    final past = nextReminderTimes(
      rule: const ReminderRule(minutesBefore: 30),
      anchor: DateTime(2026, 12, 1, 9),
      from: from,
    );
    expect(past, isEmpty);
  });

  test('выключенное напоминание ничего не планирует', () {
    expect(
      nextReminderTimes(
        rule: const ReminderRule(minutesBefore: -1),
        anchor: anchor,
        from: from,
      ),
      isEmpty,
    );
  });

  test('ежедневное повторение: до maxOccurrences дней подряд', () {
    final times = nextReminderTimes(
      rule: const ReminderRule(
        minutesBefore: 15,
        repeat: ReminderRepeat.daily,
      ),
      anchor: anchor,
      from: from,
      maxOccurrences: 4,
    );
    expect(times, hasLength(4));
    // Первый прошедший момент — «сейчас + смещение» в день якоря.
    expect(times.first, DateTime(2026, 12, 14, 17, 45));
    for (var i = 1; i < times.length; i++) {
      expect(times[i].difference(times[i - 1]), const Duration(days: 1));
    }
  });

  test('будни: сброс и воскресенье пропускаются', () {
    final times = nextReminderTimes(
      rule: const ReminderRule(
        minutesBefore: 0,
        repeat: ReminderRepeat.weekdays,
      ),
      anchor: anchor,
      from: from,
      maxOccurrences: 5,
    );
    expect(times, hasLength(5));
    for (final time in times) {
      expect(time.weekday, lessThanOrEqualTo(DateTime.friday));
    }
  });

  test('выходные: только суббота и воскресенье', () {
    final times = nextReminderTimes(
      rule: const ReminderRule(
        minutesBefore: 0,
        repeat: ReminderRepeat.weekends,
      ),
      anchor: anchor,
      from: from,
      maxOccurrences: 3,
    );
    expect(times, hasLength(3));
    for (final time in times) {
      expect(time.weekday, greaterThanOrEqualTo(DateTime.saturday));
    }
    expect(times.first, DateTime(2026, 12, 19, 18)); // суббота
  });

  test('конкретные дни недели по маске', () {
    // Пн (1) и Чт (8).
    const mask = 1 | (1 << 3);
    final times = nextReminderTimes(
      rule: const ReminderRule(
        minutesBefore: 0,
        repeat: ReminderRepeat.days,
        weekdayMask: mask,
      ),
      anchor: anchor,
      from: from,
      maxOccurrences: 4,
    );
    expect(times, hasLength(4));
    expect(times.map((t) => t.weekday).toSet(), {DateTime.monday, DateTime.thursday});
  });

  test('кастомный интервал: шаг в минутах от якоря', () {
    final times = nextReminderTimes(
      rule: const ReminderRule(
        minutesBefore: 0,
        repeat: ReminderRepeat.interval,
        intervalMinutes: 90,
      ),
      // Якорь в прошлом — первый момент подбирается от «сейчас».
      anchor: DateTime(2026, 12, 12, 9),
      from: from,
      maxOccurrences: 3,
    );
    expect(times, hasLength(3));
    expect(times.first, DateTime(2026, 12, 12, 10, 30));
    for (var i = 1; i < times.length; i++) {
      expect(times[i].difference(times[i - 1]), const Duration(minutes: 90));
    }
  });

  test('parseReminderRepeat / reminderRepeatToRaw: туда-обратно', () {
    expect(parseReminderRepeat(null), ReminderRepeat.once);
    expect(parseReminderRepeat('once'), ReminderRepeat.once);
    expect(parseReminderRepeat('daily'), ReminderRepeat.daily);
    expect(parseReminderRepeat('weekdays'), ReminderRepeat.weekdays);
    expect(parseReminderRepeat('weekends'), ReminderRepeat.weekends);
    expect(parseReminderRepeat('days:42'), ReminderRepeat.days);
    expect(parseReminderRepeat('interval:120'), ReminderRepeat.interval);
    expect(parseReminderRepeat('мусор'), ReminderRepeat.once);

    expect(
      reminderRepeatToRaw(ReminderRepeat.days, weekdayMask: 42),
      'days:42',
    );
    expect(
      reminderRepeatToRaw(ReminderRepeat.interval, intervalMinutes: 120),
      'interval:120',
    );
    expect(reminderRepeatToRaw(ReminderRepeat.weekdays), 'weekdays');
  });

  group('тихие часы', () {
    test('обычный интервал в пределах дня', () {
      const quiet = QuietHours(
        enabled: true,
        fromMinutes: 13 * 60,
        toMinutes: 15 * 60,
      );
      expect(isInQuietHours(13 * 60, quiet), isTrue);
      expect(isInQuietHours(14 * 60 + 30, quiet), isTrue);
      expect(isInQuietHours(12 * 60 + 59, quiet), isFalse);
      expect(isInQuietHours(15 * 60, quiet), isFalse);
      // Выключено — ничего не тихое.
      expect(
        isInQuietHours(14 * 60, QuietHours(fromMinutes: 13 * 60, toMinutes: 15 * 60)),
        isFalse,
      );
    });

    test('интервал через полночь: 23:00–07:00', () {
      const quiet = QuietHours(
        enabled: true,
        fromMinutes: 23 * 60,
        toMinutes: 7 * 60,
      );
      expect(isInQuietHours(23 * 60, quiet), isTrue);
      expect(isInQuietHours(2 * 60, quiet), isTrue);
      expect(isInQuietHours(6 * 60 + 59, quiet), isTrue);
      expect(isInQuietHours(7 * 60, quiet), isFalse);
      expect(isInQuietHours(22 * 60 + 59, quiet), isFalse);
    });

    test('applyQuietHours: уведомление сдвигается на конец тихих часов', () {
      const quiet = QuietHours(
        enabled: true,
        fromMinutes: 23 * 60,
        toMinutes: 7 * 60,
      );
      // 23:30 → 07:00 следующего дня.
      expect(
        applyQuietHours(DateTime(2026, 12, 14, 23, 30), quiet),
        DateTime(2026, 12, 15, 7),
      );
      // 03:00 → 07:00 того же дня.
      expect(
        applyQuietHours(DateTime(2026, 12, 14, 3), quiet),
        DateTime(2026, 12, 14, 7),
      );
      // 12:00 остаётся как есть.
      expect(
        applyQuietHours(DateTime(2026, 12, 14, 12), quiet),
        DateTime(2026, 12, 14, 12),
      );
    });

    test('applyQuietHours не ломается на границе конца дня', () {
      const quiet = QuietHours(
        enabled: true,
        fromMinutes: 22 * 60,
        toMinutes: 22 * 60 + 30,
      );
      expect(
        applyQuietHours(DateTime(2026, 12, 31, 22, 10), quiet),
        DateTime(2026, 12, 31, 22, 30),
      );
      // Тихие часы до полуночи следующего года — сдвиг через полночь.
      const nightQuiet = QuietHours(
        enabled: true,
        fromMinutes: 23 * 60,
        toMinutes: 7 * 60,
      );
      expect(
        applyQuietHours(DateTime(2026, 12, 31, 23, 59), nightQuiet),
        DateTime(2027, 1, 1, 7),
      );
    });
  });
}
