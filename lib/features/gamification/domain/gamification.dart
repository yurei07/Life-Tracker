import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';

const xpTask = 10;
const xpSubtask = 2;
const xpHabit = 5;
const xpMilestone = 15;
const xpGoal = 100;

const xpPenaltyPerHabit = 5;
const xpPenaltyPerTask = 5;
const xpPenaltyDayCap = 25;

const xpReturnGapDays = 3;
const xpReturnMultiplier = 2;
const xpShieldCap = 5;
const seasonLengthDays = 35;

/// Ключ настройки «неделя разгрузки автоматически» (SharedPreferences).
const xpAutoRecoveryKey = 'xp.autoRecovery';
const seasonActiveWeeks = 4;

/// Порог XP для уровня [level] (накопительно): 0, 100, 300, 600, 1000, …
int xpForLevel(int level) => 100 * (level - 1) * level ~/ 2;

/// Уровень по общему количеству XP (никогда не ниже 1).
int levelFromXp(int xp) {
  var level = 1;
  while (xpForLevel(level + 1) <= xp && level < 99) {
    level++;
  }
  return level;
}

/// Прогресс внутри уровня: (набрано в уровне, нужно всего до следующего).
(int, int) levelProgress(int xp) {
  final level = levelFromXp(xp);
  final floor = xpForLevel(level);
  final next = xpForLevel(level + 1);
  return (xp - floor, next - floor);
}

/// Позиция в сезоне: 4 активные недели, 5-я — «неделя разгрузки»
/// (без штрафов), затем цикл повторяется.
class SeasonInfo {
  const SeasonInfo({
    required this.dayOfCycle,
    required this.week,
    required this.isRecovery,
    this.number = 1,
  });

  /// День внутри цикла, 1–35.
  final int dayOfCycle;

  /// Неделя цикла, 1–5.
  final int week;

  /// 5-я неделя цикла — «неделя разгрузки», без штрафов.
  final bool isRecovery;

  /// Номер сезона от начала эпохи.
  final int number;
}

SeasonInfo seasonFor(DateTime today, DateTime epoch, {bool autoRecovery = true}) {
  final dayOfCycle = today.difference(epoch).inDays + 1;
  final effective = dayOfCycle < 1 ? 1 : dayOfCycle;
  final inCycle = (effective - 1) % seasonLengthDays + 1;
  final week = (inCycle - 1) ~/ 7 + 1;
  return SeasonInfo(
    dayOfCycle: inCycle,
    week: week,
    isRecovery: autoRecovery && week > seasonActiveWeeks,
    number: (effective - 1) ~/ seasonLengthDays + 1,
  );
}

/// Подряд идущие дни с хоть одной выполненной привычкой (сегодня без
/// отметки серию не рвёт). [asOf] — последний день, который считается.
int rhythmDays(List<HabitLog> logs, DateTime asOf) {
  final days = {
    for (final log in logs)
      if (log.status == LogStatus.done) log.day,
  };
  var count = 0;
  var day = dayOf(asOf);
  if (!days.contains(dayKey(day))) {
    day = addDays(day, -1);
  }
  while (days.contains(dayKey(day))) {
    count++;
    day = addDays(day, -1);
  }
  return count;
}

/// Щиты за ритм: по одному за каждые 7 дней, максимум [xpShieldCap].
int shieldsEarned(int rhythm) => (rhythm ~/ 7).clamp(0, xpShieldCap);

int shieldsAvailable({
  required int rhythm,
  required int spent,
}) => (shieldsEarned(rhythm) - spent).clamp(0, xpShieldCap);

/// Штраф за день: пропущенные обязательные привычки и просроченные
/// задачи, ограниченный сверху, чтобы не убить мотивацию.
int dayPenalty({required int missedHabits, required int overdueTasks}) {
  return (missedHabits * xpPenaltyPerHabit + overdueTasks * xpPenaltyPerTask)
      .clamp(0, xpPenaltyDayCap);
}

/// Бонус возвращения: после паузы в [xpReturnGapDays] дней и больше
/// первый день назад даёт ×[xpReturnMultiplier] XP.
bool isReturnDay(DateTime today, String? lastActiveDay) {
  if (lastActiveDay == null) return false;
  final gap = dayOf(today).difference(parseDayKey(lastActiveDay)).inDays;
  return gap >= xpReturnGapDays;
}

/// Снимок состояния для UI.
class GamificationState {
  const GamificationState({
    required this.xp,
    required this.level,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    required this.shields,
    required this.rhythm,
    required this.season,
    required this.restToday,
    required this.returnBonus,
    required this.events,
    required this.achievements,
  });

  final int xp;
  final int level;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final int shields;
  final int rhythm;
  final SeasonInfo season;
  final bool restToday;
  final bool returnBonus;
  final List<XpEvent> events;
  final List<Achievement> achievements;
}

class Achievement {
  const Achievement({required this.id, required this.unlocked});

  final String id;
  final bool unlocked;
}

const achievementIds = [
  'firstTask',
  'rhythm7',
  'level5',
  'firstGoal',
  'comeback',
  'firstSeason',
];

List<Achievement> achievementsFor({
  required List<XpEvent> events,
  required int level,
  required int rhythm,
  required int seasonDayOfCycle,
}) {
  return [
    Achievement(
      id: 'firstTask',
      unlocked: events.any((e) => e.kind == 'task' && e.delta > 0),
    ),
    Achievement(id: 'rhythm7', unlocked: rhythm >= 7),
    Achievement(id: 'level5', unlocked: level >= 5),
    Achievement(
      id: 'firstGoal',
      unlocked: events.any((e) => e.kind == 'goal' && e.delta > 0),
    ),
    Achievement(
      id: 'comeback',
      unlocked: events.any((e) => e.note.contains('×$xpReturnMultiplier')),
    ),
    Achievement(
      id: 'firstSeason',
      unlocked: seasonDayOfCycle > seasonActiveWeeks * 7,
    ),
  ];
}
