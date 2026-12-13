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

  test('parseTimeText разбирает и отклоняет время', () {
    expect(parseTimeText('14:00'), (14, 0));
    expect(parseTimeText('9:05'), (9, 5));
    expect(parseTimeText(' 23:59 '), (23, 59));
    expect(parseTimeText('00:00'), (0, 0));
    expect(parseTimeText(null), isNull);
    expect(parseTimeText(''), isNull);
    expect(parseTimeText('abc'), isNull);
    expect(parseTimeText('99:99'), isNull);
    expect(parseTimeText('24:00'), isNull);
    expect(parseTimeText('12:60'), isNull);
    expect(parseTimeText('14'), isNull);
    expect(parseTimeText('14:0:0'), isNull);
  });

  test('formatTimeText даёт канонический вид ЧЧ:ММ', () {
    expect(formatTimeText(9, 5), '09:05');
    expect(formatTimeText(14, 0), '14:00');
    // Канонический вид сортируется по строкам корректно.
    expect(formatTimeText(9, 0).compareTo(formatTimeText(10, 0)), isNegative);
  });
}
