import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository(
    ref.watch(appDatabaseProvider),
    hooks: ref.watch(xpHooksProvider),
  );
});

final habitsStreamProvider = StreamProvider<List<Habit>>((ref) {
  return ref.watch(habitRepositoryProvider).watchHabits();
});

final habitLogsStreamProvider = StreamProvider<List<HabitLog>>((ref) {
  return ref.watch(habitRepositoryProvider).watchLogs();
});

final habitSubtasksStreamProvider = StreamProvider<List<HabitSubtask>>((ref) {
  return ref.watch(habitRepositoryProvider).watchSubtasks();
});

final habitSlotsStreamProvider = StreamProvider<List<HabitSlot>>((ref) {
  return ref.watch(habitRepositoryProvider).watchSlots();
});
