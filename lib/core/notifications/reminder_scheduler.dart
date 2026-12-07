import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/notifications/notification_ids.dart';
import 'package:life_tracker/core/notifications/notification_service.dart';
import 'package:life_tracker/features/calendar/application/calendar_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/l10n/app_localizations.dart';

const reminderDefault = -2;
const reminderNever = -1;

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  final scheduler = ReminderScheduler(
    ref,
    NotificationIdRegistry(
      PrefsSyncStateStore(ref.watch(sharedPreferencesProvider)),
    ),
  );
  ref.listen(tasksStreamProvider, (_, _) => scheduler.rescheduleSafely());
  ref.listen(
    calendarEventsStreamProvider,
    (_, _) => scheduler.rescheduleSafely(),
  );
  ref.listen(habitsStreamProvider, (_, _) => scheduler.rescheduleSafely());
  ref.listen(reminderSettingsProvider, (_, _) => scheduler.rescheduleSafely());
  return scheduler;
});

class ReminderScheduler {
  ReminderScheduler(this._ref, this._ids);

  final Ref _ref;
  final NotificationIdRegistry _ids;
  bool _running = false;
  bool _pending = false;

  Future<void> rescheduleSafely() async {
    if (_running) {
      _pending = true;
      return;
    }
    _running = true;
    try {
      do {
        _pending = false;
        await reschedule();
      } while (_pending);
    } catch (_) {
      return;
    } finally {
      _running = false;
    }
  }

  Future<void> reschedule() async {
    final settings = _ref.read(reminderSettingsProvider);
    final service = _ref.read(notificationsProvider);
    await service.cancelAll();
    if (!settings.enabled) return;

    final l10n = lookupAppLocalizations(_ref.read(localeProvider));
    await service.init();
    service.configureChannel(
      name: l10n.notificationChannelName,
      description: l10n.notificationChannelDescription,
    );
    final now = DateTime.now();

    final tasks = await _ref.read(tasksStreamProvider.future);
    for (final task in tasks) {
      final dueDay = task.dueDay;
      if (task.done ||
          dueDay == null ||
          task.reminderMinutes == reminderNever) {
        continue;
      }
      final day = parseDayKey(dueDay);
      final time = _parseTime(task.dueTime);
      final morning = DateTime(
        day.year,
        day.month,
        day.day,
        settings.morningHour,
        settings.morningMinute,
      );
      final DateTime at;
      if (task.reminderMinutes == reminderDefault) {
        at = morning;
      } else {
        final due = time == null
            ? morning
            : DateTime(day.year, day.month, day.day, time.$1, time.$2);
        at = due.subtract(Duration(minutes: task.reminderMinutes));
      }
      if (!at.isAfter(now) || !settings.allowsDay(at)) continue;
      await service.scheduleTaskReminder(
        id: await _ids.allocate('task', task.id, 1),
        title: l10n.notificationTaskToday,
        body: task.title,
        at: at,
      );
    }

    final events = await _ref.read(calendarEventsStreamProvider.future);
    for (final event in events) {
      if (event.date.isEmpty || event.reminderMinutes == reminderNever) {
        continue;
      }
      final day = parseDayKey(event.date);
      final time = _parseTime(event.time);
      final moment = time == null
          ? DateTime(
              day.year,
              day.month,
              day.day,
              settings.morningHour,
              settings.morningMinute,
            )
          : DateTime(day.year, day.month, day.day, time.$1, time.$2);
      final offset = event.reminderMinutes == reminderDefault
          ? (time == null ? 0 : settings.eventDefaultMinutes)
          : event.reminderMinutes;
      final at = moment.subtract(Duration(minutes: offset));
      if (!at.isAfter(now) || !settings.allowsDay(at)) continue;
      await service.scheduleTaskReminder(
        id: await _ids.allocate('event', event.id, 1),
        title: offset > 0 ? l10n.notificationEventSoon : l10n.notificationEvent,
        body: time != null ? '${event.time} · ${event.title}' : event.title,
        at: at,
      );
    }

    final habits = await _ref.read(habitsStreamProvider.future);
    final slots = await _ref.read(habitSlotsStreamProvider.future);
    for (final habit in habits) {
      final habitIdBase = await _ids.allocate('habit', habit.id, 8);
      final byHabit = slots
          .where((slot) => slot.habitId == habit.id && slot.deletedAt == null)
          .toList();
      if (byHabit.isNotEmpty) {
        // Под-расписание: напоминание на каждый запланированный день недели
        // с темой из слота («грамматика», «слова»).
        for (final slot in byHabit) {
          final reminder = _parseTime(slot.time) ?? _parseTime(habit.reminderTime);
          if (reminder == null) continue;
          var next = DateTime(
            now.year,
            now.month,
            now.day,
            reminder.$1,
            reminder.$2,
          );
          while (next.weekday != slot.weekday || !next.isAfter(now)) {
            next = next.add(const Duration(days: 1));
          }
          if (!settings.allowsDay(next) || !isDueOn(habit, next)) continue;
          final topic = slot.topic.trim();
          await service.scheduleWeeklyReminder(
            id: habitIdBase + slot.weekday,
            title: l10n.notificationHabitTitle,
            body: topic.isEmpty ? habit.name : '${habit.name} · $topic',
            at: next,
          );
        }
        continue;
      }
      final reminder = _parseTime(habit.reminderTime);
      if (reminder == null) continue;
      for (var weekday = 1; weekday <= 7; weekday++) {
        var next = DateTime(
          now.year,
          now.month,
          now.day,
          reminder.$1,
          reminder.$2,
        );
        while (next.weekday != weekday || !next.isAfter(now)) {
          next = next.add(const Duration(days: 1));
        }
        if (!settings.allowsDay(next) || !isDueOn(habit, next)) continue;
        await service.scheduleWeeklyReminder(
          id: habitIdBase + weekday,
          title: l10n.notificationHabitTitle,
          body: habit.name,
          at: next,
        );
      }
    }

    if (settings.weeklyReport) {
      await _scheduleWeeklyReport(
        service: service,
        l10n: l10n,
        now: now,
        habits: habits,
        tasks: tasks,
        logs: await _ref.read(habitLogsStreamProvider.future),
      );
    }
  }

  Future<void> _scheduleWeeklyReport({
    required NotificationService service,
    required AppLocalizations l10n,
    required DateTime now,
    required List<Habit> habits,
    required List<Task> tasks,
    required List<HabitLog> logs,
  }) async {
    // Следующее воскресенье 20:00.
    var reportAt = DateTime(now.year, now.month, now.day, 20, 0);
    while (reportAt.weekday != DateTime.sunday || !reportAt.isAfter(now)) {
      reportAt = reportAt.add(const Duration(days: 1));
    }

    // Статистика за последние 7 дней (включая сегодня).
    final today = dayOf(now);
    var percentSum = 0;
    var percentDays = 0;
    var tasksDone = 0;
    for (var i = 0; i < 7; i++) {
      final day = addDays(today, -i);
      final summary = buildDaySummary(
        day: day,
        habits: habits,
        logs: logs,
        tasks: tasks,
        notes: const [],
        goals: const [],
      );
      if (summary.percent != null) {
        percentSum += summary.percent!;
        percentDays++;
      }
      tasksDone += summary.doneTasks.length;
    }
    final percent = percentDays == 0 ? 0 : (percentSum / percentDays).round();

    // Одноразовое: тело зависит от статистики, поэтому пересчитывается
    // при каждом reschedule (а не повторяется со старым текстом).
    await service.scheduleTaskReminder(
      id: await _ids.allocate('report', 'weekly', 1),
      title: l10n.reportTitle,
      body: l10n.reportBody(percent, tasksDone),
      at: reportAt,
    );
  }

  (int, int)? _parseTime(String? value) {
    if (value == null || !value.contains(':')) return null;
    final parts = value.split(':');
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return (hour, minute);
  }
}
