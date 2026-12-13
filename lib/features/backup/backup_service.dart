// ignore_for_file: prefer_initializing_formals

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/features/calendar/application/calendar_providers.dart';
import 'package:life_tracker/features/checkin/application/day_entry_providers.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

enum BackupErrorCode { notBackup, unsupportedVersion }

class BackupException implements Exception {
  const BackupException(this.code);

  final BackupErrorCode code;
}

class BackupResult {
  const BackupResult({required this.applied});

  /// Сколько записей из файла было передано в базу (включая «удалённые»).
  final int applied;
}

/// Резервная копия всех данных приложения: полный дамп таблиц
/// в том же формате, что использует синхронизация ([SyncChange]),
/// поэтому импорт сливает данные по правилу last-write-wins
/// и не затирает более свежие локальные правки.
class BackupService {
  BackupService({required List<Syncable> repositories})
    : _repositories = repositories;

  static const formatId = 'life-tracker-backup';
  static const formatVersion = 1;

  final List<Syncable> _repositories;

  /// Собирает все записи всех таблиц, включая мягко удалённые:
  /// надгробия сохраняют согласованность с другими устройствами.
  Future<Map<String, dynamic>> export() async {
    final changes = <Map<String, dynamic>>[];
    for (final repository in _repositories) {
      changes.addAll(
        (await repository.changesSince(0)).map((change) => change.toJson()),
      );
    }
    return {
      'format': formatId,
      'version': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'changes': changes,
    };
  }

  Future<BackupResult> import(Map<String, dynamic> data) async {
    if (data['format'] != formatId) {
      throw const BackupException(BackupErrorCode.notBackup);
    }
    final version = data['version'];
    if (version is! int || version > formatVersion) {
      // Копии из более новых версий приложения могут содержать
      // поля, которые эта версия не понимает.
      throw const BackupException(BackupErrorCode.unsupportedVersion);
    }
    final rawChanges = data['changes'];
    if (rawChanges is! List) {
      throw const BackupException(BackupErrorCode.notBackup);
    }
    final changes = <SyncChange>[];
    for (final item in rawChanges) {
      if (item is! Map) {
        throw const BackupException(BackupErrorCode.notBackup);
      }
      try {
        changes.add(SyncChange.fromJson(Map<String, dynamic>.from(item)));
      } catch (_) {
        throw const BackupException(BackupErrorCode.notBackup);
      }
    }
    // Как при синхронизации: каждый репозиторий берёт из общего
    // списка изменения своих таблиц.
    for (final repository in _repositories) {
      await repository.applyChanges(changes);
    }
    return BackupResult(applied: changes.length);
  }
}

/// Список репозиториев должен совпадать с используемым для синхронизации
/// (lib/features/sync/sync_controller.dart).
final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    repositories: [
      ref.watch(habitRepositoryProvider),
      ref.watch(taskRepositoryProvider),
      ref.watch(noteRepositoryProvider),
      ref.watch(calendarRepositoryProvider),
      ref.watch(goalRepositoryProvider),
      ref.watch(dayEntryRepositoryProvider),
    ],
  );
});
