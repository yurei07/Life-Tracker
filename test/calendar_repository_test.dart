import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/calendar/data/calendar_repository.dart';

void main() {
  late AppDatabase db;
  late CalendarRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = CalendarRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('событие хранит важность и цвет и синхронизируется', () async {
    await repository.addEvent(
      title: 'Встреча',
      date: '2026-10-28',
      time: '14:00',
      priority: 'high',
      color: 0xFFF43F5E,
      body: 'Обсудить проект',
    );
    final local = (await repository.watchEvents().first).single;
    expect(local.priority, 'high');
    expect(local.color, 0xFFF43F5E);

    final changes = await repository.changesSince(0);
    final payload = changes.single.data;
    expect(payload['priority'], 'high');

    final restoredDb = AppDatabase(NativeDatabase.memory());
    addTearDown(restoredDb.close);
    final restored = CalendarRepository(restoredDb);
    await restored.applyChanges(changes);
    final event = (await restored.watchEvents().first).single;
    expect(event.priority, 'high');
    expect(event.time, '14:00');

    await restored.updateEvent(
      event.id,
      title: 'Встреча',
      body: 'Перенесли',
      time: null,
      priority: 'low',
      color: 0xFF42BE65,
    );
    final updated = (await restored.watchEvents().first).single;
    expect(updated.priority, 'low');
    expect(updated.time, isNull);
  });
}
