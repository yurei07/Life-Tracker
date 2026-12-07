import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final notificationsProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  ref.onDispose(service.dispose);
  return service;
});

class NotificationService {
  String _channelName = 'Tasks and reminders';
  String _channelDescription = 'Reminders about tasks and events';

  void configureChannel({required String name, required String description}) {
    _channelName = name;
    _channelDescription = description;
  }

  NotificationService();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Moscow'));
    }

    const android = AndroidInitializationSettings('ic_notification');
    const initSettings = InitializationSettings(android: android);
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    await init();
    if (at.isBefore(DateTime.now().add(const Duration(minutes: 1)))) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'life_tracker_tasks',
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_notification',
      ),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> scheduleWeeklyReminder({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'life_tracker_tasks',
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_notification',
      ),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id: id);

  Future<void> cancelAll() => _plugin.cancelAll();

  void dispose() {}
}

final reminderSettingsProvider =
    NotifierProvider<ReminderSettingsController, ReminderSettings>(
      ReminderSettingsController.new,
    );

class ReminderSettings {
  const ReminderSettings({
    this.enabled = true,
    this.morningHour = 9,
    this.morningMinute = 0,
    this.eventDefaultMinutes = 10,
    this.weekdays = 127,
    this.weeklyReport = true,
  });

  final bool enabled;
  final int morningHour;
  final int morningMinute;
  final int eventDefaultMinutes;
  final int weekdays;
  final bool weeklyReport;

  bool allowsDay(DateTime day) => ((weekdays >> (day.weekday - 1)) & 1) == 1;

  ReminderSettings copyWith({
    bool? enabled,
    int? morningHour,
    int? morningMinute,
    int? eventDefaultMinutes,
    int? weekdays,
    bool? weeklyReport,
  }) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      eventDefaultMinutes: eventDefaultMinutes ?? this.eventDefaultMinutes,
      weekdays: weekdays ?? this.weekdays,
      weeklyReport: weeklyReport ?? this.weeklyReport,
    );
  }
}

class ReminderSettingsController extends Notifier<ReminderSettings> {
  static const _enabled = 'reminders.enabled';
  static const _morning = 'reminders.morning';
  static const _morningMinute = 'reminders.morningMinute';
  static const _eventDefault = 'reminders.eventDefault';
  static const _weekdays = 'reminders.weekdays';
  static const _weeklyReport = 'reminders.weeklyReport';

  @override
  ReminderSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return ReminderSettings(
      enabled: prefs.getBool(_enabled) ?? true,
      morningHour: prefs.getInt(_morning) ?? 9,
      morningMinute: prefs.getInt(_morningMinute) ?? 0,
      eventDefaultMinutes: prefs.getInt(_eventDefault) ?? 10,
      weekdays: prefs.getInt(_weekdays) ?? 127,
      weeklyReport: prefs.getBool(_weeklyReport) ?? true,
    );
  }

  Future<void> save(ReminderSettings next) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_enabled, next.enabled);
    await prefs.setInt(_morning, next.morningHour);
    await prefs.setInt(_morningMinute, next.morningMinute);
    await prefs.setInt(_eventDefault, next.eventDefaultMinutes);
    await prefs.setInt(_weekdays, next.weekdays);
    await prefs.setBool(_weeklyReport, next.weeklyReport);
    state = next;
  }
}
