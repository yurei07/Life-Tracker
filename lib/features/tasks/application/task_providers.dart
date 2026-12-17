import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository(
    ref.watch(appDatabaseProvider),
    hooks: ref.watch(xpHooksProvider),
  );
});

final tasksStreamProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(taskRepositoryProvider).watchTasks();
});

final taskSubtasksStreamProvider = StreamProvider<List<TaskSubtask>>((ref) {
  return ref.watch(taskRepositoryProvider).watchSubtasks();
});
