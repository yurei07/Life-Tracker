import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/insights/domain/insight_logic.dart';
import 'package:life_tracker/features/backup/csv_export.dart';

DaySummary _summary(
  DateTime day, {
  required int done,
  required int total,
}) {
  return DaySummary(
    day: day,
    habitsDue: total,
    habitsDone: done,
    doneHabitNames: const [],
    doneTasks: const [],
    plannedTasks: 0,
    notesTouched: const [],
    goalsUpdated: const [],
  );
}

void main() {
  group('activityLevel', () {
    test('делит процент на четыре уровня, null — нулевой', () {
      expect(activityLevel(null), 0);
      expect(activityLevel(0), 1);
      expect(activityLevel(24), 1);
      expect(activityLevel(25), 2);
      expect(activityLevel(49), 2);
      expect(activityLevel(50), 3);
      expect(activityLevel(74), 3);
      expect(activityLevel(75), 4);
      expect(activityLevel(100), 4);
    });
  });

  group('yearHeatmapMonthWeeks', () {
    test('подпись месяца — в неделе, содержащей 1-е число', () {
      // 2026-01-05 — понедельник; 1 февраля — воскресенье (неделя 3),
      // 1 марта — воскресенье (неделя 7).
      final labels = yearHeatmapMonthWeeks(DateTime(2026, 1, 5), 8);
      expect(labels, {0: 1, 3: 2, 7: 3});
    });

    test('месяц, начинающийся с понедельника, подписывается сразу', () {
      // 2026-06-01 — понедельник; 1 июля — среда (неделя 4).
      final labels = yearHeatmapMonthWeeks(DateTime(2026, 6, 1), 5);
      expect(labels, {0: 6, 4: 7});
    });
  });

  group('buildWeeklyReview', () {
    final today = DateTime(2026, 12, 13); // воскресенье
    final weekStart = startOfWeek(today); // понедельник 2026-12-07

    test('считает процент, лучший день и динамику', () {
      final summaries = <String, DaySummary>{
        // Текущая неделя: 7, 8, 9, 10, 11, 12 декабря.
        dayKey(addDays(weekStart, 0)): _summary(
          addDays(weekStart, 0),
          done: 2,
          total: 4,
        ), // 50%
        dayKey(addDays(weekStart, 1)): _summary(
          addDays(weekStart, 1),
          done: 4,
          total: 4,
        ), // 100% — лучший
        dayKey(addDays(weekStart, 2)): _summary(
          addDays(weekStart, 2),
          done: 1,
          total: 4,
        ), // 25%
        // Прошлая неделя: 30 и 1 декабря.
        dayKey(addDays(weekStart, -7)): _summary(
          addDays(weekStart, -7),
          done: 1,
          total: 4,
        ), // 25%
        dayKey(addDays(weekStart, -6)): _summary(
          addDays(weekStart, -6),
          done: 3,
          total: 4,
        ), // 75%
      };
      final review = buildWeeklyReview(
        today: today,
        summaryFor: (day) => summaries[dayKey(day)] ?? _summary(day, done: 0, total: 0),
      );
      // (2+4+1)/(4+4+4) = 58%.
      expect(review.percent, 58);
      expect(review.bestDay, addDays(weekStart, 1));
      expect(review.bestDayPercent, 100);
      // (1+3)/(4+4) = 50%.
      expect(review.prevPercent, 50);
      expect(review.delta, 8);
      expect(review.habitsDone, 7);
      expect(review.habitsDue, 12);
    });

    test('без данных — честные null', () {
      final review = buildWeeklyReview(
        today: today,
        summaryFor: (day) => _summary(day, done: 0, total: 0),
      );
      expect(review.percent, isNull);
      expect(review.bestDay, isNull);
      expect(review.prevPercent, isNull);
      expect(review.delta, isNull);
    });
  });

  group('buildInsights', () {
    DayRecord record(
      DateTime day, {
      int? mood,
      int? energy,
      double? sleep,
      int? percent,
    }) {
      return DayRecord(
        day: day,
        mood: mood,
        energy: energy,
        sleepHours: sleep,
        planPercent: percent,
      );
    }

    test('мало данных — пусто', () {
      final records = [
        for (var i = 0; i < 9; i++)
          record(DateTime(2026, 11, 1 + i), mood: 3, energy: 3, sleep: 7),
      ];
      expect(buildInsights(records), isEmpty);
      expect(insightSampleCount(records), 9);
    });

    test('связь сна и настроения обнаруживается', () {
      // Достаточно дней: много сна — высокое настроение, мало — низкое.
      final records = [
        for (var i = 0; i < 14; i++)
          record(
            DateTime(2026, 11, 1 + i),
            mood: i.isEven ? 5 : 2,
            energy: 3,
            sleep: i.isEven ? 9 : 5,
          ),
      ];
      final insights = buildInsights(records);
      expect(insights, isNotEmpty);
      final sleepMood = insights.where(
        (insight) => insight.kind == InsightKind.sleepMood,
      );
      expect(sleepMood, isNotEmpty);
      expect(sleepMood.first.positive, isTrue);
      expect(sleepMood.first.samples, 14);
    });

    test('полное выполнение привычек связано с настроением', () {
      final records = [
        for (var i = 0; i < 12; i++)
          record(
            DateTime(2026, 11, 1 + i),
            mood: i.isEven ? 4 : 2,
            energy: 3,
            sleep: 7,
            percent: i.isEven ? 100 : 40,
          ),
      ];
      final insights = buildInsights(records);
      expect(
        insights.any(
          (insight) =>
              insight.kind == InsightKind.habitsMood && insight.positive,
        ),
        isTrue,
      );
    });

    test('шумные данные не дают ложных инсайтов', () {
      final records = [
        for (var i = 0; i < 20; i++)
          record(
            DateTime(2026, 11, 1 + i),
            mood: 3,
            energy: 3,
            sleep: 6 + (i % 3) * 0.5,
            percent: 50,
          ),
    ];
      expect(buildInsights(records), isEmpty);
    });
  });

  group('buildCsvSummary', () {
    test('заголовок и строки, null — пустые поля', () {
      final csv = buildCsvSummary([
        CsvDayRow(
          day: '2026-12-13',
          habitsDone: 3,
          habitsDue: 4,
          tasksDone: 2,
          mood: 4,
          energy: 3,
          sleepHours: 7.5,
        ),
        const CsvDayRow(day: '2026-12-12'),
      ]);
      expect(
        csv,
        'date,habits_done,habits_due,tasks_done,mood,energy,sleep_hours\n'
        '2026-12-13,3,4,2,4,3,7.5\n'
        '2026-12-12,,,,,,\n',
      );
    });

    test('экранирование по RFC 4180', () {
      expect(csvField('просто'), 'просто');
      expect(csvField('a,b'), '"a,b"');
      expect(csvField('кавычки "внутри"'), '"кавычки ""внутри"""');
      expect(csvField('перенос\nстроки'), '"перенос\nстроки"');
      expect(csvField(null), '');
      expect(csvField(7.5), '7.5');
    });
  });
}
