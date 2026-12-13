import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';

void main() {
  group('logicalDayOf', () {
    test('без сдвига равен календарному дню', () {
      final now = DateTime(2026, 12, 13, 23, 59);
      expect(logicalDayOf(now), DateTime(2026, 12, 13));
      expect(
        logicalDayOf(DateTime(2026, 12, 14, 0, 0)),
        DateTime(2026, 12, 14),
      );
    });

    test('ночь до сдвига относится к предыдущему дню', () {
      const shift = 300; // 05:00
      expect(
        logicalDayOf(DateTime(2026, 12, 14, 0, 30), shiftMinutes: shift),
        DateTime(2026, 12, 13),
      );
      expect(
        logicalDayOf(DateTime(2026, 12, 14, 4, 59), shiftMinutes: shift),
        DateTime(2026, 12, 13),
      );
      expect(
        logicalDayOf(DateTime(2026, 12, 14, 5, 0), shiftMinutes: shift),
        DateTime(2026, 12, 14),
      );
      expect(
        logicalDayOf(DateTime(2026, 12, 14, 5, 1), shiftMinutes: shift),
        DateTime(2026, 12, 14),
      );
    });

    test('граница месяца не ломается', () {
      expect(
        logicalDayOf(DateTime(2027, 1, 1, 2, 0), shiftMinutes: 180),
        DateTime(2026, 12, 31),
      );
    });
  });

  group('nextLogicalDayBoundary', () {
    test('до полуночи следующая граница — полночь', () {
      final now = DateTime(2026, 12, 13, 20, 0);
      expect(
        nextLogicalDayBoundary(now),
        DateTime(2026, 12, 14, 0, 0),
      );
    });

    test('в полночь без сдвига граница — через сутки', () {
      final now = DateTime(2026, 12, 13, 0, 0);
      expect(
        nextLogicalDayBoundary(now),
        DateTime(2026, 12, 14, 0, 0),
      );
    });

    test('со сдвигом 05:00 граница — ближайшие 5 утра', () {
      expect(
        nextLogicalDayBoundary(
          DateTime(2026, 12, 13, 3, 0),
          shiftMinutes: 300,
        ),
        DateTime(2026, 12, 13, 5, 0),
      );
      expect(
        nextLogicalDayBoundary(
          DateTime(2026, 12, 13, 5, 0),
          shiftMinutes: 300,
        ),
        DateTime(2026, 12, 14, 5, 0),
      );
    });
  });
}
