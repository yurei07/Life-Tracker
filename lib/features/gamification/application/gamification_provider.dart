import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

/// Снимок прокачки: пересчитывается при смене дня и при изменении
/// привычек/дел (поселение штрафов идемпотентно).
final gamificationProvider = FutureProvider<GamificationState>((
  ref,
) async {
  final today = ref.watch(todayProvider);
  final habits = await ref.watch(habitsStreamProvider.future);
  final logs = await ref.watch(habitLogsStreamProvider.future);
  final tasks = await ref.watch(tasksStreamProvider.future);
  return ref
      .watch(xpServiceProvider)
      .load(today: today, habits: habits, logs: logs, tasks: tasks);
});
