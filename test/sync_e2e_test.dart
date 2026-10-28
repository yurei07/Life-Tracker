import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/media/media_client.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

void main() {
  final syncUrl = Platform.environment['LT_SYNC_URL'];
  final syncToken = Platform.environment['LT_SYNC_TOKEN'];

  setUpAll(() {
    HttpOverrides.global = null;
  });

  test(
    'два устройства обмениваются привычкой через настоящий сервер',
    () async {
      final dbA = AppDatabase(NativeDatabase.memory());
      final dbB = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        await dbA.close();
        await dbB.close();
      });
      final repoA = HabitRepository(dbA);
      final repoB = HabitRepository(dbB);
      final syncA = SyncService(
        repositories: [repoA],
        store: MemorySyncStateStore(),
      );
      final syncB = SyncService(
        repositories: [repoB],
        store: MemorySyncStateStore(),
      );
      final name = 'e2e-${DateTime.now().millisecondsSinceEpoch}';

      await repoA.createHabit(
        HabitDraft(
          name: name,
          kind: HabitKind.check,
          target: 1,
          unit: '',
          schedule: ScheduleKind.daily,
          weekdays: 0x7F,
          timesPerWeek: 3,
          color: 0xFF2E7D6B,
        ),
      );
      final sentByA = await syncA.sync(baseUrl: syncUrl!, token: syncToken!);
      expect(sentByA.sent, greaterThanOrEqualTo(1));

      await syncB.sync(baseUrl: syncUrl, token: syncToken);
      final onB = (await repoB.watchHabits().first).singleWhere(
        (habit) => habit.name == name,
      );

      await repoB.deleteHabit(onB.id);
      await syncB.sync(baseUrl: syncUrl, token: syncToken);
      await syncA.sync(baseUrl: syncUrl, token: syncToken);
      final onA = await repoA.watchHabits().first;
      expect(onA.where((habit) => habit.id == onB.id), isEmpty);
    },
    skip: syncUrl == null || syncToken == null
        ? 'задай LT_SYNC_URL и LT_SYNC_TOKEN'
        : false,
  );

  test(
    'задача, заметка и фото проходят через сервер и удаляются',
    () async {
      final dbA = AppDatabase(NativeDatabase.memory());
      final dbB = AppDatabase(NativeDatabase.memory());
      final tasksA = TaskRepository(dbA);
      final tasksB = TaskRepository(dbB);
      final notesA = NoteRepository(dbA);
      final notesB = NoteRepository(dbB);
      final syncA = SyncService(
        repositories: [tasksA, notesA],
        store: MemorySyncStateStore(),
      );
      final syncB = SyncService(
        repositories: [tasksB, notesB],
        store: MemorySyncStateStore(),
      );
      final media = MediaClient(baseUrl: syncUrl!, token: syncToken!);
      addTearDown(() async {
        media.close();
        await dbA.close();
        await dbB.close();
      });

      final stamp = DateTime.now().millisecondsSinceEpoch;
      final taskTitle = 'e2e-задача-$stamp';
      final noteTitle = 'e2e-заметка-$stamp';
      final photoId = 'e2e-$stamp';

      await tasksA.addTask(taskTitle, dueDay: '2026-10-26');
      await notesA.addNote(
        title: noteTitle,
        body: 'Фото должно лежать в media',
        photoId: photoId,
      );

      final bytes = Uint8List.fromList(_tinyPng);
      await media.upload(id: photoId, bytes: bytes, mimeType: 'image/png');
      addTearDown(() async {
        try {
          await media.delete(photoId);
        } catch (_) {}
      });

      await syncA.sync(baseUrl: syncUrl, token: syncToken);
      await syncB.sync(baseUrl: syncUrl, token: syncToken);

      final taskOnB = (await tasksB.watchTasks().first).singleWhere(
        (t) => t.title == taskTitle,
      );
      final noteOnB = (await notesB.watchNotes().first).singleWhere(
        (n) => n.title == noteTitle,
      );
      expect(noteOnB.photoId, photoId);

      final response = await http.get(
        Uri.parse('$syncUrl/api/media/$photoId'),
        headers: {'Authorization': 'Bearer $syncToken'},
      );
      expect(response.statusCode, 200);
      expect(response.bodyBytes, bytes);

      await tasksB.setDone(taskOnB.id, true);
      await notesB.deleteNote(noteOnB.id);
      await syncB.sync(baseUrl: syncUrl, token: syncToken);
      await syncA.sync(baseUrl: syncUrl, token: syncToken);

      expect(await notesA.watchNotes().first, isEmpty);
      final syncedTask = (await tasksA.watchTasks().first).singleWhere(
        (t) => t.id == taskOnB.id,
      );
      expect(syncedTask.done, isTrue);
    },
    skip: syncUrl == null || syncToken == null
        ? 'задай LT_SYNC_URL и LT_SYNC_TOKEN'
        : false,
  );
}

const _tinyPng = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];
