import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';

void main() {
  test('parseDayKey разбирает корректный ключ', () {
    final day = parseDayKey('2026-02-27');
    expect(day.year, 2026);
    expect(day.month, 2);
    expect(day.day, 27);
  });

  test('parseDayKey переживает мусорные ключи', () {
    for (final key in ['', 'abc', '2026', '2026-13-01', '2026-02-31', 'x-y-z']) {
      expect(parseDayKey(key), DateTime(2000), reason: 'ключ: $key');
    }
  });

  test('parseDayKey не нормализует несуществующий день месяца', () {
    final day = parseDayKey('2026-02-30');
    expect(day.month, 1, reason: 'DateTime(2026, 2, 30) -> март, это мусор');
  });
}
