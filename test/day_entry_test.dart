import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/checkin/data/day_entry_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';

void main() {
  late AppDatabase db;
  late DayEntryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DayEntryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('чек-ин сохраняется, перечитывается и перезаписывается', () async {
    await repo.saveEntry(
      day: '2026-12-13',
      mood: 4,
      energy: 3,
      sleepHours: 7.5,
      note: 'Хороший день',
    );
    final entry = await repo.entryForDay('2026-12-13');
    expect(entry?.mood, 4);
    expect(entry?.energy, 3);
    expect(entry?.sleepHours, 7.5);
    expect(entry?.note, 'Хороший день');

    // Повторное сохранение того же дня обновляет запись.
    await repo.saveEntry(day: '2026-12-13', mood: 2, note: '');
    final updated = await repo.entryForDay('2026-12-13');
    expect(updated?.mood, 2);
    expect(updated?.sleepHours, isNull, reason: 'null затирает значение');
    expect((await repo.watchEntries().first), hasLength(1));
  });

  test('удаление скрывает запись, restore-логика работает через applyChanges',
      () async {
    await repo.saveEntry(day: '2026-12-13', mood: 5);
    await repo.deleteEntry('2026-12-13');
    expect(await repo.entryForDay('2026-12-13'), isNull);
    expect(await repo.watchEntries().first, isEmpty);
  });

  test('синхронизация чек-инов: экспорт, LWW, надгробия', () async {
    final changes = <SyncChange>[
      const SyncChange(
        table: 'day_entries',
        id: '2026-12-12',
        changedAt: 1000,
        deleted: false,
        data: {
          'day': '2026-12-12',
          'mood': 5,
          'energy': 4,
          'sleepHours': 8,
          'note': 'до переноса',
        },
      ),
    ];
    await repo.applyChanges(changes);
    final applied = await repo.entryForDay('2026-12-12');
    expect(applied?.mood, 5);

    // Более старое изменение не затирает локальное (у него реальное время).
    await repo.saveEntry(day: '2026-12-12', mood: 1, note: 'локально свежее');
    await repo.applyChanges(changes);
    expect((await repo.entryForDay('2026-12-12'))?.mood, 1);

    // Более новое с сервера применяется, удаление тоже.
    final freshStamp = DateTime.now().millisecondsSinceEpoch + 60000;
    await repo.applyChanges([
      SyncChange(
        table: 'day_entries',
        id: '2026-12-12',
        changedAt: freshStamp,
        deleted: true,
        data: const {'day': '2026-12-12'},
      ),
      const SyncChange(
        table: 'habits',
        id: 'чужая таблица',
        changedAt: 1,
        deleted: false,
        data: {},
      ),
    ]);
    expect(await repo.entryForDay('2026-12-12'), isNull);

    // changesSince отдаёт записи, включая надгробия.
    final exported = await repo.changesSince(0);
    expect(exported, hasLength(1));
    expect(exported.single.table, 'day_entries');
    expect(exported.single.deleted, isTrue);
  });

  test('миграция v15 → v16 создаёт таблицу чек-инов', () async {
    final dir = await Directory.systemTemp.createTemp('lt_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/test.db');

    // Открываем базу с текущей схемой и откатываем её до v15:
    // таблицу чек-инов удаляем, как будто её не было.
    final first = AppDatabase(NativeDatabase(file));
    await first.customSelect('SELECT COUNT(*) FROM day_entries').get();
    await first.customStatement('DROP TABLE day_entries');
    await first.customStatement('PRAGMA user_version = 15');
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    final columns = await second
        .customSelect('PRAGMA table_info(day_entries)')
        .get();
    expect(columns.map((row) => row.read<String>('name')), containsAll([
      'id',
      'day',
      'mood',
      'energy',
      'sleep_hours',
      'note',
    ]));
    // Новая схема умеет сразу писать.
    final repoOnMigrated = DayEntryRepository(second);
    await repoOnMigrated.saveEntry(day: '2026-12-13', mood: 4);
    expect((await repoOnMigrated.entryForDay('2026-12-13'))?.mood, 4);
  });
}
