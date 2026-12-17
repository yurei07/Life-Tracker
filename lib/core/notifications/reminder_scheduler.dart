import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/notifications/notification_ids.dart';
import 'package:life_tracker/core/notifications/notification_service.dart';
import 'package:life_tracker/core/notifications/reminder_entries.dart';
import 'package:life_tracker/core/notifications/reminder_rules.dart';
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

/// Сколько будущих повторов напоминания планируется единовременно.
/// Планировщик перезапускается при каждом старте приложения и изменении
/// данных, поэтому горизонта в неделю достаточно.
const _scheduledOccurrences = 6;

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
    final quiet = QuietHours(
      enabled: settings.quietEnabled,
      fromMinutes: settings.quietFromMinutes,
      toMinutes: settings.quietToMinutes,
    );

    final tasks = await _ref.read(tasksStreamProvider.future);
    for (final task in tasks) {
      final dueDay = task.dueDay;
      if (task.done || dueDay == null) continue;
      final day = parseDayKey(dueDay);
      final time = _parseTime(task.dueTime);
      final morning = DateTime(
        day.year,
        day.month,
        day.day,
        settings.morningHour,
        settings.morningMinute,
      );
      final due = time == null
          ? morning
          : DateTime(day.year, day.month, day.day, time.$1, time.$2);
      final entries = decodeReminderEntries(task.remindersJson);
      if (entries.isNotEmpty) {
        // Несколько напоминаний задачи: каждое получает свой диапазон id,
        // повтор задачи применяется к каждому из них.
        for (var entryIndex = 0; entryIndex < entries.length; entryIndex++) {
          await _scheduleEntryReminder(
            service: service,
            now: now,
            quiet: quiet,
            settings: settings,
            kind: 'trm',
            recordId: task.id,
            entryIndex: entryIndex,
            entry: entries[entryIndex],
            anchor: due,
            repeatRaw: task.reminderRepeat,
            title: l10n.notificationTaskToday,
            body: task.title,
          );
        }
        continue;
      }
      // «По умолчанию» у задачи — утром в день задачи; с повторами —
      // в сам момент задачи.
      await _scheduleRecordReminder(
        service: service,
        now: now,
        quiet: quiet,
        settings: settings,
        kind: 'trm',
        recordId: task.id,
        reminderMinutes: task.reminderMinutes,
        reminderRepeat: task.reminderRepeat,
        anchor: due,
        defaultAnchor: parseReminderRepeat(task.reminderRepeat) ==
                ReminderRepeat.once
            ? morning
            : due,
        defaultOffset: 0,
        title: l10n.notificationTaskToday,
        body: task.title,
      );
    }

    final events = await _ref.read(calendarEventsStreamProvider.future);
    for (final event in events) {
      if (event.date.isEmpty) continue;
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
      final entries = decodeReminderEntries(event.remindersJson);
      if (entries.isNotEmpty) {
        // Несколько напоминаний события: «за N минут» или в точное время
        // дня события; каждое со своим диапазоном id.
        for (var entryIndex = 0; entryIndex < entries.length; entryIndex++) {
          await _scheduleEntryReminder(
            service: service,
            now: now,
            quiet: quiet,
            settings: settings,
            kind: 'erm',
            recordId: event.id,
            entryIndex: entryIndex,
            entry: entries[entryIndex],
            anchor: moment,
            repeatRaw: event.reminderRepeat,
            title: l10n.notificationEvent,
            body: time != null ? '${event.time} · ${event.title}' : event.title,
          );
        }
        continue;
      }
      // «По умолчанию» у события — за eventDefaultMinutes до начала
      // (без времени — в «утро» дня).
      final defaultOffset = time == null ? 0 : settings.eventDefaultMinutes;
      await _scheduleRecordReminder(
        service: service,
        now: now,
        quiet: quiet,
        settings: settings,
        kind: 'erm',
        recordId: event.id,
        reminderMinutes: event.reminderMinutes,
        reminderRepeat: event.reminderRepeat,
        anchor: moment,
        defaultAnchor: moment,
        defaultOffset: defaultOffset,
        title: event.reminderMinutes == reminderDefault && defaultOffset > 0
            ? l10n.notificationEventSoon
            : l10n.notificationEvent,
        body: time != null ? '${event.time} · ${event.title}' : event.title,
      );
    }

    await _scheduleCheckinReminders(
      service: service,
      l10n: l10n,
      now: now,
      quiet: quiet,
      settings: settings,
    );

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
            next = addDays(next, 1);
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
          next = addDays(next, 1);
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
        quiet: quiet,
        habits: habits,
        tasks: tasks,
        logs: await _ref.read(habitLogsStreamProvider.future),
      );
    }
  }

  /// Единая логика напоминаний задачи/события: якорный момент (дата + время),
  /// смещение «за N минут» и повтор (разово/ежедневно/будни/выходные/
  /// дни недели/интервал). Каждый момент сдвигается из тихих часов.
  /// «По умолчанию» (reminderMinutes == -2) использует [defaultAnchor]
  /// и [defaultOffset]: у задачи это утро дня, у события — заранее.
  Future<void> _scheduleRecordReminder({
    required NotificationService service,
    required DateTime now,
    required QuietHours quiet,
    required ReminderSettings settings,
    required String kind,
    required String recordId,
    required int reminderMinutes,
    required String reminderRepeat,
    required DateTime anchor,
    required DateTime defaultAnchor,
    required int defaultOffset,
    required String title,
    required String body,
  }) async {
    if (reminderMinutes == reminderNever) return;
    final isDefault = reminderMinutes == reminderDefault;
    final rule = ReminderRule(
      minutesBefore: isDefault
          ? defaultOffset
          : (reminderMinutes < 0 ? 0 : reminderMinutes),
      repeat: parseReminderRepeat(reminderRepeat),
      weekdayMask: _maskFromRaw(reminderRepeat),
      intervalMinutes: _intervalFromRaw(reminderRepeat),
    );
    if (!rule.enabled) return;
    final times = nextReminderTimes(
      rule: rule,
      anchor: isDefault ? defaultAnchor : anchor,
      from: now,
      maxOccurrences: _scheduledOccurrences,
    );
    if (times.isEmpty) return;
    final base = await _ids.allocate(kind, recordId, _scheduledOccurrences);
    for (var i = 0; i < times.length; i++) {
      final at = applyQuietHours(times[i], quiet);
      if (!at.isAfter(now) || !settings.allowsDay(at)) continue;
      await service.scheduleTaskReminder(
        id: base + i,
        title: title,
        body: body,
        at: at,
      );
    }
  }

  /// Напоминание из нового списка (за N минут или в точное время).
  /// [entryIndex] выделяет стабильный диапазон id для каждого пункта.
  Future<void> _scheduleEntryReminder({
    required NotificationService service,
    required DateTime now,
    required QuietHours quiet,
    required ReminderSettings settings,
    required String kind,
    required String recordId,
    required int entryIndex,
    required ReminderEntry entry,
    required DateTime anchor,
    required String repeatRaw,
    required String title,
    required String body,
  }) async {
    final repeat = parseReminderRepeat(repeatRaw);
    final rule = ReminderRule(
      minutesBefore: 0,
      repeat: repeat,
      weekdayMask: _maskFromRaw(repeatRaw),
      intervalMinutes: _intervalFromRaw(repeatRaw),
    );
    final entryAnchor = reminderTrigger(entry, anchor);
    final times = nextReminderTimes(
      rule: rule,
      anchor: entryAnchor,
      from: now,
      maxOccurrences: _scheduledOccurrences,
    );
    if (times.isEmpty) return;
    final base = await _ids.allocate(
      '$kind$entryIndex',
      recordId,
      _scheduledOccurrences,
    );
    for (var i = 0; i < times.length; i++) {
      final at = applyQuietHours(times[i], quiet);
      if (!at.isAfter(now) || !settings.allowsDay(at)) continue;
      await service.scheduleTaskReminder(
        id: base + i,
        title: title,
        body: body,
        at: at,
      );
    }
  }

  Future<void> _scheduleCheckinReminders({
    required NotificationService service,
    required AppLocalizations l10n,
    required DateTime now,
    required QuietHours quiet,
    required ReminderSettings settings,
  }) async {
    final entries = <(bool, int, String, String)>[
      if (settings.morningCheckin)
        (
          true,
          settings.morningCheckinMinutes,
          l10n.checkinMorningTitle,
          l10n.checkinMorningBody,
        ),
      if (settings.eveningCheckin)
        (
          false,
          settings.eveningCheckinMinutes,
          l10n.checkinEveningTitle,
          l10n.checkinEveningBody,
        ),
    ];
    for (final (morning, minutes, title, body) in entries) {
      final base = await _ids.allocate(
        'checkin',
        morning ? 'morning' : 'evening',
        7,
      );
      var day = DateTime(now.year, now.month, now.day);
      var scheduled = 0;
      for (var i = 0; i < 8 && scheduled < 7; i++) {
        var at = DateTime(
          day.year,
          day.month,
          day.day,
          minutes ~/ 60,
          minutes % 60,
        );
        at = applyQuietHours(at, quiet);
        if (at.isAfter(now) && settings.allowsDay(at)) {
          await service.scheduleTaskReminder(
            id: base + scheduled,
            title: title,
            body: body,
            at: at,
          );
          scheduled++;
        }
        day = addDays(day, 1);
      }
    }
  }

  Future<void> _scheduleWeeklyReport({
    required NotificationService service,
    required AppLocalizations l10n,
    required DateTime now,
    required QuietHours quiet,
    required List<Habit> habits,
    required List<Task> tasks,
    required List<HabitLog> logs,
  }) async {
    // Следующее воскресенье 20:00.
    var reportAt = DateTime(now.year, now.month, now.day, 20, 0);
    while (reportAt.weekday != DateTime.sunday || !reportAt.isAfter(now)) {
      reportAt = addDays(reportAt, 1);
    }
    reportAt = applyQuietHours(reportAt, quiet);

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

  (int, int)? _parseTime(String? value) => parseTimeText(value);
}

int _maskFromRaw(String raw) {
  if (!raw.startsWith('days:')) return 0;
  return int.tryParse(raw.substring(5)) ?? 0;
}

int _intervalFromRaw(String raw) {
  if (!raw.startsWith('interval:')) return 0;
  return int.tryParse(raw.substring(9)) ?? 0;
}
