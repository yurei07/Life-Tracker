import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/notifications/notification_service.dart';
import 'package:life_tracker/l10n/app_localizations.dart';
import 'package:life_tracker/features/calendar/application/calendar_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  return ReminderScheduler(ref);
});

class ReminderScheduler {
  ReminderScheduler(this._ref);

  final Ref _ref;

  Future<void> reschedule() async {
    final settings = _ref.read(reminderSettingsProvider);
    if (!settings.enabled) return;
    final service = _ref.read(notificationsProvider);
    final l10n = lookupAppLocalizations(_ref.read(localeProvider));
    await service.cancelAll();
    await service.init();
    service.configureChannel(
      name: l10n.notificationChannelName,
      description: l10n.notificationChannelDescription,
    );

    final now = DateTime.now();
    final tasks = await _ref.read(tasksStreamProvider.future);
    for (final task in tasks.take(10)) {
      if (task.done) continue;
      if (task.dueDay == null) continue;
      final parts = task.dueDay!.split('-').map(int.parse).toList();
      final due = DateTime(parts[0], parts[1], parts[2], settings.morningHour);
      if (due.isBefore(now)) continue;
      await service.scheduleTaskReminder(
        id: task.id.hashCode & 0x7fffffff,
        title: l10n.notificationTaskToday,
        body: task.title,
        at: due,
      );
    }

    final events = await _ref.read(calendarEventsStreamProvider.future);
    for (final event in events.take(10)) {
      if (event.date.isEmpty) continue;
      final parts = event.date.split('-').map(int.parse).toList();
      if (event.time != null && event.time!.contains(':')) {
        final t = event.time!.split(':');
        final h = int.tryParse(t[0]) ?? 9;
        final m = int.tryParse(t[1]) ?? 0;
        final at = DateTime(
          parts[0],
          parts[1],
          parts[2],
          h,
          m,
        ).subtract(const Duration(minutes: 10));
        if (at.isAfter(now)) {
          await service.scheduleTaskReminder(
            id: event.id.hashCode & 0x7fffffff,
            title: l10n.notificationEventSoon,
            body: event.time != null
                ? '${event.time} · ${event.title}'
                : event.title,
            at: at,
          );
        }
        continue;
      }
      final at = DateTime(parts[0], parts[1], parts[2], 9, 0);
      if (at.isAfter(now)) {
        await service.scheduleTaskReminder(
          id: (event.id.hashCode + 1) & 0x7fffffff,
          title: l10n.notificationEvent,
          body: event.title,
          at: at,
        );
      }
    }
  }
}
