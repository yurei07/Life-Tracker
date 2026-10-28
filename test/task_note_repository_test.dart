import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';

void main() {
  late AppDatabase db;
  late TaskRepository tasks;
  late NoteRepository notes;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tasks = TaskRepository(db);
    notes = NoteRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('задача создаётся, отмечается и попадает в выгрузку', () async {
    await tasks.addTask('Позвонить', dueDay: '2026-10-26');
    final task = (await tasks.watchTasks().first).single;
    expect(task.title, 'Позвонить');
    expect(task.dueDay, '2026-10-26');
    expect(task.done, isFalse);

    await tasks.setDone(task.id, true);
    final changes = await tasks.changesSince(0);
    expect(changes.single.data['done'], isTrue);

    await tasks.deleteTask(task.id);
    expect(await tasks.watchTasks().first, isEmpty);
    expect((await tasks.changesSince(0)).single.deleted, isTrue);
  });

  test('устаревшее изменение задачи не перезаписывает локальное', () async {
    await tasks.addTask('Новая');
    final task = (await tasks.watchTasks().first).single;

    await tasks.applyChanges([
      SyncChange(
        table: 'tasks',
        id: task.id,
        changedAt: 1,
        deleted: false,
        data: {'id': task.id, 'title': 'Старая', 'dueDay': null, 'done': true},
      ),
    ]);

    final stored = (await tasks.watchTasks().first).single;
    expect(stored.title, 'Новая');
    expect(stored.done, isFalse);
  });

  test('более новая задача с сервера применяется', () async {
    await tasks.addTask('Локальная');
    final task = (await tasks.watchTasks().first).single;

    await tasks.applyChanges([
      SyncChange(
        table: 'tasks',
        id: task.id,
        changedAt: 9999999999999,
        deleted: false,
        data: {
          'id': task.id,
          'title': 'С сервера',
          'dueDay': '2026-10-27',
          'done': true,
        },
      ),
    ]);

    final stored = (await tasks.watchTasks().first).single;
    expect(stored.title, 'С сервера');
    expect(stored.done, isTrue);
  });

  test('заметка хранит фото и синхронизируется', () async {
    await notes.addNote(
      title: 'Идея',
      body: 'Сфотографировать доску',
      photoId: 'photo-12345678',
    );
    final note = (await notes.watchNotes().first).single;
    expect(note.photoId, 'photo-12345678');

    final change = (await notes.changesSince(0)).single;
    expect(change.table, 'notes');
    expect(change.data['photoId'], 'photo-12345678');
    expect(change.data['title'], 'Идея');
  });

  test('обновление заметки с сервера меняет текст и фото', () async {
    await notes.addNote(title: 'Старая', body: 'текст');
    final note = (await notes.watchNotes().first).single;

    await notes.applyChanges([
      SyncChange(
        table: 'notes',
        id: note.id,
        changedAt: 9999999999999,
        deleted: false,
        data: {
          'id': note.id,
          'title': 'Новая',
          'body': 'новый текст',
          'photoId': 'photo-abcdefgh',
          'createdAt': note.createdAt.millisecondsSinceEpoch,
        },
      ),
    ]);

    final stored = (await notes.watchNotes().first).single;
    expect(stored.title, 'Новая');
    expect(stored.body, 'новый текст');
    expect(stored.photoId, 'photo-abcdefgh');
  });

  test('удалённая заметка скрывается и помечается в выгрузке', () async {
    await notes.addNote(title: 'Удалить', body: '');
    final note = (await notes.watchNotes().first).single;

    await notes.deleteNote(note.id);

    expect(await notes.watchNotes().first, isEmpty);
    final exists = await (db.select(
      db.notes,
    )..where((row) => row.id.equals(note.id))).getSingle();
    expect(exists.deletedAt, isNotNull);
  });
}
