import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/shared/document/document_block.dart';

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

  test('редактирование задачи обновляет поля и список подзадач', () async {
    final id = await tasks.addTask(
      'Черновик',
      subtasks: const [
        TaskSubtaskDraft(title: 'Оставить'),
        TaskSubtaskDraft(title: 'Удалить'),
      ],
    );
    final before = await tasks.subtasksForTask(id);
    expect(before, hasLength(2));

    await tasks.updateTask(
      id,
      const TaskDraft(
        title: 'Готово',
        notes: 'Новое описание',
        priority: 'low',
        tags: 'личное',
        color: 0xFF22D3EE,
        pinned: true,
      ),
      subtasks: [
        TaskSubtaskDraft(id: before.first.id, title: 'Оставить', done: true),
        const TaskSubtaskDraft(title: 'Новый шаг'),
      ],
    );

    final task = (await tasks.watchTasks().first).single;
    expect(task.title, 'Готово');
    expect(task.priority, 'low');
    expect(task.pinned, isTrue);
    final after = await tasks.subtasksForTask(id);
    expect(after, hasLength(2));
    expect(after.first.id, before.first.id);
    expect(after.first.done, isTrue);
    expect(after.any((item) => item.title == 'Удалить'), isFalse);
  });

  test('расширенные поля задачи и подзадачи синхронизируются', () async {
    await tasks.addTask(
      'Большая задача',
      notes: 'Описание',
      dueDay: '2026-10-28',
      dueTime: '18:30',
      priority: 'high',
      tags: 'работа,срочно',
      color: 0xFFF43F5E,
      pinned: true,
      subtasks: const [
        TaskSubtaskDraft(title: 'Первый шаг', done: true),
        TaskSubtaskDraft(title: 'Второй шаг'),
      ],
    );
    final changes = await tasks.changesSince(0);
    final restoredDb = AppDatabase(NativeDatabase.memory());
    addTearDown(restoredDb.close);
    final restored = TaskRepository(restoredDb);
    await restored.applyChanges(changes);

    final task = (await restored.watchTasks().first).single;
    expect(task.notes, 'Описание');
    expect(task.dueTime, '18:30');
    expect(task.priority, 'high');
    expect(task.tags, 'работа,срочно');
    expect(task.color, 0xFFF43F5E);
    expect(task.pinned, isTrue);
    final subtasks = await restored.subtasksForTask(task.id);
    expect(subtasks, hasLength(2));
    expect(subtasks.first.done, isTrue);

    await restored.deleteTask(task.id);
    expect(await restored.watchSubtasks().first, isEmpty);
    expect(
      (await restored.changesSince(0))
          .where((change) => change.table == 'task_subtasks')
          .every((change) => change.deleted),
      isTrue,
    );
  });

  test('обычное обновление заметки не стирает блоки и теги', () async {
    final blocks = [
      DocumentBlock.create(DocumentBlockType.heading1).copyWith(text: 'План'),
      DocumentBlock.create(DocumentBlockType.todo)
          .copyWith(text: 'Сделать', checked: true),
    ];
    await notes.addNote(
      title: 'Документ',
      body: 'старое превью',
      blocks: blocks,
      tags: const ['#учеба', 'проект'],
      icon: 'school',
    );
    final note = (await notes.watchNotes().first).single;
    await notes.updateNote(
      note.id,
      title: 'Документ',
      body: 'Новое совместимое превью',
      photoId: null,
    );

    final stored = (await notes.watchNotes().first).single;
    expect(stored.blocksJson, isNotNull);
    expect(decodeDocumentBlocks(stored.blocksJson), hasLength(2));
    expect(stored.tags, 'учеба,проект');
    expect(stored.icon, 'school');
    final payload = (await notes.changesSince(0)).single.data;
    expect(payload['icon'], 'school');
    expect(payload['tags'], 'учеба,проект');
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
