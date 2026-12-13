/// Один день в «дневнике»: самочувствие из чек-ина плюс процент
/// выполнения плана привычек/задач за этот день.
class DayRecord {
  const DayRecord({
    required this.day,
    this.mood,
    this.energy,
    this.sleepHours,
    this.planPercent,
  });

  final DateTime day;
  final int? mood; // 1..5
  final int? energy; // 1..5
  final double? sleepHours;
  final int? planPercent;
}

enum InsightKind { sleepMood, sleepEnergy, habitsMood, habitsEnergy }

/// Найденная закономерность: «в дни с X показатель Y выше/ниже на [diff]».
class HabitInsight {
  const HabitInsight({
    required this.kind,
    required this.diff,
    required this.samples,
    required this.positive,
  });

  final InsightKind kind;

  /// Средняя разница показателя между «хорошими» и «плохими» днями
  /// в шкале показателя (например, +0.8 балла настроения).
  final double diff;
  final int samples;
  final bool positive;
}

class _Pairing {
  const _Pairing(this.factor, this.metric);

  /// Фактор дня (например, сон или «все привычки сделаны»).
  final double? Function(DayRecord record) factor;

  /// Измеряемый показатель (настроение или энергия).
  final int? Function(DayRecord record) metric;
}

/// Считает простые и понятные закономерности по накопленным чек-инам:
/// - связи сна с настроением и энергией (медианное разделение);
/// - связь полного выполнения привычек с настроением и энергией.
/// Возвращает максимум три самые выраженные; пусто — если данных мало
/// (меньше [minSamples] дней с нужной парой значений) или закономерностей нет.
List<HabitInsight> buildInsights(
  List<DayRecord> records, {
  int minSamples = 10,
  double minDiff = 0.5,
}) {
  const pairings = <(InsightKind, _Pairing)>[
    (InsightKind.sleepMood, _Pairing(_sleep, _mood)),
    (InsightKind.sleepEnergy, _Pairing(_sleep, _energy)),
    (InsightKind.habitsMood, _Pairing(_allHabits, _mood)),
    (InsightKind.habitsEnergy, _Pairing(_allHabits, _energy)),
  ];

  final results = <HabitInsight>[];
  for (final (kind, pairing) in pairings) {
    final diff = _medianSplitDiff(
      records,
      factor: pairing.factor,
      metric: pairing.metric,
      minSamples: minSamples,
    );
    if (diff != null && diff.abs() >= minDiff) {
      results.add(
        HabitInsight(
          kind: kind,
          diff: diff,
          samples: records
              .where(
                (record) =>
                    pairing.factor(record) != null &&
                    pairing.metric(record) != null,
              )
              .length,
          positive: diff > 0,
        ),
      );
    }
  }
  results.sort((a, b) => b.diff.abs().compareTo(a.diff.abs()));
  return results.take(3).toList();
}

/// Число дней с заполненной парой «фактор + показатель».
int insightSampleCount(List<DayRecord> records) {
  return records
      .where(
        (record) =>
            record.mood != null &&
            record.energy != null &&
            record.sleepHours != null,
      )
      .length;
}

/// Разница средних показателя между верхней и нижней половиной дней,
/// разделённых по рангу фактора (устойчиво к повторяющимся значениям).
/// Возвращает null, если данных мало или половины пусты.
double? _medianSplitDiff(
  List<DayRecord> records, {
  required double? Function(DayRecord record) factor,
  required int? Function(DayRecord record) metric,
  required int minSamples,
}) {
  final paired = <(double, int)>[
    for (final record in records)
      if (factor(record) != null && metric(record) != null)
        (factor(record)!, metric(record)!),
  ];
  if (paired.length < minSamples) return null;
  paired.sort((a, b) => a.$1.compareTo(b.$1));
  final half = paired.length ~/ 2;
  if (half == 0) return null;
  final lows = paired.take(half);
  final highs = paired.skip(half);
  double average(Iterable<(double, int)> values) =>
      values.map((p) => p.$2).reduce((a, b) => a + b) / values.length;
  return average(highs) - average(lows);
}

double? _sleep(DayRecord record) => record.sleepHours;

/// 1 — план дня выполнен полностью, 0 — нет; null — плана не было.
double? _allHabits(DayRecord record) {
  final percent = record.planPercent;
  if (percent == null) return null;
  return percent >= 100 ? 1.0 : 0.0;
}

int? _mood(DayRecord record) => record.mood;
int? _energy(DayRecord record) => record.energy;
