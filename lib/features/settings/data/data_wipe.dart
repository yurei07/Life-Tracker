import 'package:drift/drift.dart' show Variable;
import 'package:life_tracker/data/database/app_database.dart';

/// Мягко удаляет все пользовательские записи (deletedAt/changedAt = сейчас),
/// чтобы синхронизация разнесла удаление на другие устройства.
/// Возвращает число удалённых записей.
Future<int> wipeAllData(AppDatabase db) async {
  final now = DateTime.now();
  final changedAt = now.millisecondsSinceEpoch;
  const tables = [
    'habits',
    'habit_logs',
    'habit_subtasks',
    'habit_slots',
    'tasks',
    'task_subtasks',
    'notes',
    'calendar_events',
    'goals',
    'day_entries',
  ];
  var affected = 0;
  await db.transaction(() async {
    for (final table in tables) {
      affected += await db.customUpdate(
        'UPDATE $table SET deleted_at = ?, changed_at = ?, updated_at = ? '
        'WHERE deleted_at IS NULL',
        variables: [
          Variable<DateTime>(now),
          Variable<int>(changedAt),
          Variable<DateTime>(now),
        ],
      );
    }
  });
  return affected;
}
