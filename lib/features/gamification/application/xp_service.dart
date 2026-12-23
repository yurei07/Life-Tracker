import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/gamification/data/xp_repository.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';

final xpServiceProvider = Provider<XpService>((ref) {
  return XpService(
    ref.watch(appDatabaseProvider),
    ref.watch(sharedPreferencesProvider),
  );
});

final xpHooksProvider = Provider<XpHooks>((ref) {
  return XpHooks(ref.watch(xpServiceProvider));
});

const _epochKey = 'xp.epochDay';
const _lastSettleKey = 'xp.lastSettleDay';

/// Тонкий хук для репозиториев: записывает XP за локальные действия
/// пользователя (синхронизация и бэкапы эти события не создают).
class XpHooks {
  const XpHooks(this._service);

  final XpService _service;

  Future<void> record(String kind, String targetId, {bool undo = false}) {
    return _service.record(kind, targetId, undo: undo);
  }
}

class XpService {
  XpService(this._db, this._prefs);

  final AppDatabase _db;
  final SharedPreferences _prefs;
  XpRepository? _repo;

  XpRepository get _events => _repo ??= XpRepository(_db);

  DateTime _logicalToday() {
    final shift = _prefs.getInt('settings.dayEndShift') ?? 0;
    return logicalDayOf(DateTime.now(), shiftMinutes: shift);
  }

  bool _autoRecovery() => _prefs.getBool(xpAutoRecoveryKey) ?? true;

  /// Записывает начисление/откат XP за действие. В день возвращения
  /// (пауза от [xpReturnGapDays] дней) начисление умножается.
  Future<void> record(String kind, String targetId, {bool undo = false}) async {
    final base = switch (kind) {
      'task' => xpTask,
      'subtask' => xpSubtask,
      'habit' => xpHabit,
      'milestone' => xpMilestone,
      'goal' => xpGoal,
      _ => 0,
    };
    if (base == 0) return;
    final key = dayKey(_logicalToday());
    var delta = undo ? -base : base;
    var note = '';
    if (!undo && isReturnDay(_logicalToday(), await _events.lastPositiveDay())) {
      delta *= xpReturnMultiplier;
      note = '×$xpReturnMultiplier';
    }
    await _events.add(
      day: key,
      kind: undo ? '${kind}_undo' : kind,
      delta: delta,
      targetId: targetId,
      note: note,
    );
  }

  /// Обрабатывает пропущенные дни от прошлого поселения до вчера:
  /// штрафы за обязательные привычки и просроченные задачи, спасение
  /// щитом, недели разгрузки и дни отдыха штрафов не начисляют.
  Future<void> settle({
    required DateTime today,
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<Task> tasks,
  }) async {
    final epochKey = _prefs.getString(_epochKey);
    if (epochKey == null) {
      await _prefs.setString(_epochKey, dayKey(today));
      await _prefs.setString(_lastSettleKey, dayKey(addDays(today, -1)));
      return;
    }
    final epoch = parseDayKey(epochKey);
    final stored = _prefs.getString(_lastSettleKey);
    var day = addDays(parseDayKey(stored ?? dayKey(addDays(epoch, -1))), 1);
    while (day.isBefore(dayOf(today))) {
      if (!day.isBefore(epoch)) {
        await _settleDay(day, habits: habits, logs: logs, tasks: tasks, epoch: epoch);
      }
      await _prefs.setString(_lastSettleKey, dayKey(day));
      day = addDays(day, 1);
    }
  }

  Future<void> _settleDay(
    DateTime day, {
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<Task> tasks,
    required DateTime epoch,
  }) async {
    final key = dayKey(day);
    if (await _events.hasDayKind(key, 'rest')) return;
    if (seasonFor(day, epoch, autoRecovery: _autoRecovery()).isRecovery) {
      return;
    }

    final logsByHabit = {
      for (final log in logs)
        if (log.day == key) log.habitId: log,
    };
    var missed = 0;
    for (final habit in habits) {
      if (habit.scheduleKind == ScheduleKind.weekly) continue;
      if (day.isBefore(parseDayKey(habit.createdDay))) continue;
      if (!isDueOn(habit, day)) continue;
      final log = logsByHabit[habit.id];
      if (isCompleted(habit, log) || isFrozen(log)) continue;
      missed++;
    }

    var overdue = 0;
    for (final task in tasks) {
      if (task.done || task.deletedAt != null || task.dueDay == null) continue;
      if (task.dueDay == key) overdue++;
    }

    final penalty = dayPenalty(missedHabits: missed, overdueTasks: overdue);
    if (penalty <= 0) return;

    final spent = (await _events.byKind('shield')).length;
    final shields = shieldsAvailable(
      rhythm: rhythmDays(logs, addDays(day, -1)),
      spent: spent,
    );
    if (shields > 0) {
      await _events.add(day: key, kind: 'shield', delta: 0, note: '$missed/$overdue');
      return;
    }
    await _events.add(day: key, kind: 'penalty', delta: -penalty, note: '$missed/$overdue');
  }

  /// Замораживает штрафы сегодняшнего дня (кнопка «День отдыха / Болею»).
  Future<void> markRestDay() async {
    final key = dayKey(_logicalToday());
    if (await _events.hasDayKind(key, 'rest')) return;
    await _events.add(day: key, kind: 'rest', delta: 0);
  }

  Future<void> unmarkRestDay() async {
    await _events.deleteDayKind(dayKey(_logicalToday()), 'rest');
  }

  /// Итог дня: поселение + полный снимок состояния для UI.
  Future<GamificationState> load({
    required DateTime today,
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<Task> tasks,
  }) async {
    await settle(today: today, habits: habits, logs: logs, tasks: tasks);
    final events = await _events.all();
    final total = events.fold<int>(0, (sum, event) => sum + event.delta);
    final xp = total < 0 ? 0 : total;
    final level = levelFromXp(xp);
    final (intoLevel, forLevel) = levelProgress(xp);
    final rhythm = rhythmDays(logs, today);
    final spent = events.where((event) => event.kind == 'shield').length;
    final shields = shieldsAvailable(rhythm: rhythm, spent: spent);
    final restToday = await _events.hasDayKind(dayKey(today), 'rest');
    final epochKey = _prefs.getString(_epochKey) ?? dayKey(today);
    final season = seasonFor(
      today,
      parseDayKey(epochKey),
      autoRecovery: _autoRecovery(),
    );
    return GamificationState(
      xp: xp,
      level: level,
      xpIntoLevel: intoLevel,
      xpForNextLevel: forLevel,
      shields: shields,
      rhythm: rhythm,
      season: season,
      restToday: restToday,
      returnBonus: isReturnDay(today, await _events.lastPositiveDay()),
      events: events,
      achievements: achievementsFor(
        events: events,
        level: level,
        rhythm: rhythm,
        seasonDayOfCycle: season.dayOfCycle,
      ),
    );
  }
}
