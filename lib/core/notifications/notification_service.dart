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

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _exactAllowed = false;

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
      _exactAllowed =
          await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestExactAlarmsPermission() ==
          true;
    }
  }

  /// Запрашивает разрешение на уведомления (Android 13+) и возвращает,
  /// выдано ли оно сейчас. После первого отказа система больше не показывает
  /// диалог — тогда пользователь направляется в системные настройки.
  Future<bool> requestPermissions() async {
    await init();
    if (!Platform.isAndroid) return true;
    final granted =
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<void> _ensureExactPermission() async {
    if (!Platform.isAndroid || _exactAllowed) return;
    _exactAllowed =
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestExactAlarmsPermission() ==
        true;
  }

  AndroidScheduleMode get _scheduleMode =>
      _exactAllowed
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

  NotificationDetails _details() => NotificationDetails(
    android: AndroidNotificationDetails(
      'life_tracker_tasks',
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    ),
  );

  Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    await init();
    await _ensureExactPermission();
    if (at.isBefore(DateTime.now().add(const Duration(minutes: 1)))) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details(),
      androidScheduleMode: _scheduleMode,
    );
  }

  Future<void> scheduleWeeklyReminder({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    await init();
    await _ensureExactPermission();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details(),
      androidScheduleMode: _scheduleMode,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// Показывает уведомление немедленно — «Тестовое уведомление»
  /// и утренние/вечерние напоминания о чек-ине в момент их времени.
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.show(id: id, title: title, body: body, notificationDetails: _details());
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
    this.quietEnabled = false,
    this.quietFromMinutes = 22 * 60,
    this.quietToMinutes = 8 * 60,
    this.morningCheckin = false,
    this.morningCheckinMinutes = 9 * 60,
    this.eveningCheckin = false,
    this.eveningCheckinMinutes = 21 * 60,
  });

  final bool enabled;
  final int morningHour;
  final int morningMinute;
  final int eventDefaultMinutes;
  final int weekdays;
  final bool weeklyReport;
  final bool quietEnabled;
  final int quietFromMinutes;
  final int quietToMinutes;
  final bool morningCheckin;
  final int morningCheckinMinutes;
  final bool eveningCheckin;
  final int eveningCheckinMinutes;

  bool allowsDay(DateTime day) => ((weekdays >> (day.weekday - 1)) & 1) == 1;

  ReminderSettings copyWith({
    bool? enabled,
    int? morningHour,
    int? morningMinute,
    int? eventDefaultMinutes,
    int? weekdays,
    bool? weeklyReport,
    bool? quietEnabled,
    int? quietFromMinutes,
    int? quietToMinutes,
    bool? morningCheckin,
    int? morningCheckinMinutes,
    bool? eveningCheckin,
    int? eveningCheckinMinutes,
  }) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      eventDefaultMinutes: eventDefaultMinutes ?? this.eventDefaultMinutes,
      weekdays: weekdays ?? this.weekdays,
      weeklyReport: weeklyReport ?? this.weeklyReport,
      quietEnabled: quietEnabled ?? this.quietEnabled,
      quietFromMinutes: quietFromMinutes ?? this.quietFromMinutes,
      quietToMinutes: quietToMinutes ?? this.quietToMinutes,
      morningCheckin: morningCheckin ?? this.morningCheckin,
      morningCheckinMinutes: morningCheckinMinutes ?? this.morningCheckinMinutes,
      eveningCheckin: eveningCheckin ?? this.eveningCheckin,
      eveningCheckinMinutes: eveningCheckinMinutes ?? this.eveningCheckinMinutes,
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
  static const _quietEnabled = 'reminders.quietEnabled';
  static const _quietFrom = 'reminders.quietFrom';
  static const _quietTo = 'reminders.quietTo';
  static const _morningCheckin = 'reminders.morningCheckin';
  static const _morningCheckinMinutes = 'reminders.morningCheckinMinutes';
  static const _eveningCheckin = 'reminders.eveningCheckin';
  static const _eveningCheckinMinutes = 'reminders.eveningCheckinMinutes';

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
      quietEnabled: prefs.getBool(_quietEnabled) ?? false,
      quietFromMinutes: (prefs.getInt(_quietFrom) ?? 22 * 60).clamp(0, 1439),
      quietToMinutes: (prefs.getInt(_quietTo) ?? 8 * 60).clamp(0, 1439),
      morningCheckin: prefs.getBool(_morningCheckin) ?? false,
      morningCheckinMinutes:
          (prefs.getInt(_morningCheckinMinutes) ?? 9 * 60).clamp(0, 1439),
      eveningCheckin: prefs.getBool(_eveningCheckin) ?? false,
      eveningCheckinMinutes:
          (prefs.getInt(_eveningCheckinMinutes) ?? 21 * 60).clamp(0, 1439),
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
    await prefs.setBool(_quietEnabled, next.quietEnabled);
    await prefs.setInt(_quietFrom, next.quietFromMinutes);
    await prefs.setInt(_quietTo, next.quietToMinutes);
    await prefs.setBool(_morningCheckin, next.morningCheckin);
    await prefs.setInt(_morningCheckinMinutes, next.morningCheckinMinutes);
    await prefs.setBool(_eveningCheckin, next.eveningCheckin);
    await prefs.setInt(_eveningCheckinMinutes, next.eveningCheckinMinutes);
    state = next;
  }
}
