import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/notifications/reminder_entries.dart';

void main() {
  test('список напоминаний переживает JSON round-trip', () {
    final entries = [
      const ReminderEntry(minutesBefore: 1440),
      const ReminderEntry(minutesBefore: 0),
      const ReminderEntry(time: '09:30'),
    ];
    final restored = decodeReminderEntries(encodeReminderEntries(entries));
    expect(restored, hasLength(3));
    expect(restored[0].minutesBefore, 1440);
    expect(restored[1].minutesBefore, 0);
    expect(restored[2].time, '09:30');
    expect(restored[2].isOffset, isFalse);
  });

  test('битый JSON и мусорные элементы пропускаются', () {
    expect(decodeReminderEntries(null), isEmpty);
    expect(decodeReminderEntries(''), isEmpty);
    expect(decodeReminderEntries('не json'), isEmpty);
    final restored = decodeReminderEntries(
      '[{"minutes":"oops"},{"minutes":-5},{"time":"25:99"},{"time":"10:00"},'
      '"мусор",{"minutes":30}]',
    );
    expect(restored, hasLength(2));
    expect(restored[0].time, '10:00');
    expect(restored[1].minutesBefore, 30);
  });

  test('старое одиночное напоминание превращается в список', () {
    expect(legacyReminderToEntries(-1, defaultMinutes: 10), isEmpty);
    expect(
      legacyReminderToEntries(-2, defaultMinutes: 10).single.minutesBefore,
      10,
    );
    expect(
      legacyReminderToEntries(45, defaultMinutes: 10).single.minutesBefore,
      45,
    );
  });

  test('момент срабатывания: смещение и точное время', () {
    final moment = DateTime(2026, 12, 20, 14, 0);
    final before = reminderTrigger(
      const ReminderEntry(minutesBefore: 90),
      moment,
    );
    expect(before, DateTime(2026, 12, 20, 12, 30));

    final exact = reminderTrigger(const ReminderEntry(time: '09:30'), moment);
    expect(exact, DateTime(2026, 12, 20, 9, 30));

    // У события без времени «день» — это день момента.
    final allDay = reminderTrigger(const ReminderEntry(time: '09:30'), dayOf(moment));
    expect(allDay, DateTime(2026, 12, 20, 9, 30));
  });
}
