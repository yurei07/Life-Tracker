import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/habits/domain/habit_folders.dart';
import 'package:life_tracker/features/sync/sync_change.dart';

HabitDraft _draft(String folder) => HabitDraft(
  name: 'Зарядка',
  kind: HabitKind.check,
  target: 1,
  unit: '',
  schedule: ScheduleKind.daily,
  weekdays: 0x7F,
  timesPerWeek: 3,
  color: 0xFF2E7D6B,
  folder: folder,
);

void main() {
  test('папка привычки сохраняется и уходит в синхронизацию', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = HabitRepository(db);
    final id = await repo.createHabit(_draft('work'));

    final changes = await repo.changesSince(0);
    final habit = changes.singleWhere((change) => change.table == 'habits');
    expect(habit.data['folder'], 'work');

    await repo.updateHabit(id, _draft('health'));
    final stored = (await repo.watchHabits().first).single;
    expect(habitFolderOf(stored), 'health');
  });

  test('привычка без папки с сервера попадает в «Личное»', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = HabitRepository(db);
    await repo.applyChanges([
      SyncChange(
        table: 'habits',
        id: 'old-habit',
        changedAt: 1,
        deleted: false,
        data: {
          'name': 'Старая',
          'kind': 'check',
          'scheduleKind': 'daily',
          'color': 0xFF2E7D6B,
          'createdDay': '2026-10-01',
        },
      ),
    ]);
    final habit = (await repo.watchHabits().first).single;
    expect(habitFolderOf(habit), 'personal');
  });
}
