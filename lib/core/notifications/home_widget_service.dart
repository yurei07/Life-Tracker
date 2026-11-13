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
  service.update();
  return service;
});

/// Sends a compact, already-localized snapshot to the native Android widget.
class HomeWidgetService {
  HomeWidgetService(this._ref);

  final Ref _ref;
  static const _channel = MethodChannel('life_tracker/home_widget');

  Future<void> update() async {
    if (!Platform.isAndroid) return;

    final locale = _ref.read(localeProvider).languageCode;
    final tasks = _ref.read(tasksStreamProvider).value ?? const <Task>[];
    final habits = _ref.read(habitsStreamProvider).value ?? const <Habit>[];
    final logs = _ref.read(habitLogsStreamProvider).value ?? const <HabitLog>[];

    final snapshot = buildWidgetSnapshot(
      now: DateTime.now(),
      tasks: tasks,
      habits: habits,
      logs: logs,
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
