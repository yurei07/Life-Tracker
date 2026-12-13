import 'dart:io';

import 'package:flutter/services.dart';

/// Открывает системные настройки уведомлений и точных будильников
/// через платформенный канал (реализация — в MainActivity.kt).
class NotificationSettingsLink {
  static const _channel = MethodChannel('life_tracker/home_widget');

  /// Настройки уведомлений приложения (Android 13+: POST_NOTIFICATIONS).
  static Future<void> openNotificationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } catch (_) {
      // Настройки недоступны — тихо игнорируем.
    }
  }

  /// Специальный доступ «Будильники и напоминания» (Android 14+).
  static Future<void> openExactAlarmSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openExactAlarmSettings');
    } catch (_) {
      // Настройки недоступны — тихо игнорируем.
    }
  }
}
