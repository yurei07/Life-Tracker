import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/notifications/home_widget_snapshot.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/data/database/app_database.dart';

final homeWidgetSyncProvider = Provider<HomeWidgetService>((ref) {
  final service = HomeWidgetService(ref);
  ref.listen(tasksStreamProvider, (_, _) => service.update());
  ref.listen(habitsStreamProvider, (_, _) => service.update());
  ref.listen(habitLogsStreamProvider, (_, _) => service.update());
  ref.listen(localeProvider, (_, _) => service.update());
  ref.listen(habitSlotsStreamProvider, (_, _) => service.update());
  service.applyWidgetToggles();
  service.update();
  return service;
});

/// Sends a compact, already-localized snapshot to the native Android widget.
class HomeWidgetService {
  HomeWidgetService(this._ref);

  final Ref _ref;
  static const _channel = MethodChannel('life_tracker/home_widget');
  static const _togglesKey = 'widget.pendingToggles';

  /// Применяет отметки, сделанные в виджете, пока приложение не работало.
  Future<void> applyWidgetToggles() async {
    if (!Platform.isAndroid) return;
    final prefs = _ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_togglesKey);
    if (raw == null || raw.isEmpty) return;
    await prefs.remove(_togglesKey);
    final repo = _ref.read(taskRepositoryProvider);
    try {
      final list = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      for (final entry in list) {
        final id = entry['id'] as String?;
        if (id == null) continue;
        await repo.setDone(id, entry['done'] as bool? ?? true);
      }
    } catch (_) {
      // Битая запись не должна ломать запуск.
    }
  }

  Future<void> update() async {
    if (!Platform.isAndroid) return;

    final locale = _ref.read(localeProvider).languageCode;
    final tasks = _ref.read(tasksStreamProvider).value ?? const <Task>[];
    final habits = _ref.read(habitsStreamProvider).value ?? const <Habit>[];
    final logs = _ref.read(habitLogsStreamProvider).value ?? const <HabitLog>[];
    final slots = _ref.read(habitSlotsStreamProvider).value ?? const <HabitSlot>[];

    final snapshot = buildWidgetSnapshot(
      now: DateTime.now(),
      dayShiftMinutes: _ref.read(dayEndShiftProvider),
      tasks: tasks,
      habits: habits,
      logs: logs,
      slots: slots,
      english: locale == 'en',
      localeTag: locale,
    );

    try {
      await _channel.invokeMethod<void>('update', snapshot);
    } on MissingPluginException {
      // The channel is unavailable in tests and on non-Android embeddings.
    } on PlatformException {
      // A widget update must never interrupt task editing in the app.
    }
  }
}
