import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/features/calendar/application/calendar_providers.dart';
import 'package:life_tracker/features/checkin/application/day_entry_providers.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

enum SyncPhase { idle, running, ok, error }

const syncLastOkAtKey = 'sync.lastOkAt';

class SyncState {
  const SyncState({
    this.phase = SyncPhase.idle,
    this.lastSyncAt,
    this.sent = 0,
    this.received = 0,
    this.error,
  });

  final SyncPhase phase;
  final DateTime? lastSyncAt;
  final int sent;
  final int received;
  final SyncErrorCode? error;
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    repositories: [
      ref.watch(habitRepositoryProvider),
      ref.watch(taskRepositoryProvider),
      ref.watch(noteRepositoryProvider),
      ref.watch(calendarRepositoryProvider),
      ref.watch(goalRepositoryProvider),
      ref.watch(dayEntryRepositoryProvider),
    ],
    store: PrefsSyncStateStore(ref.watch(sharedPreferencesProvider)),
  );
  ref.onDispose(service.dispose);
  return service;
});

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

class SyncController extends Notifier<SyncState> {
  static const _fullResyncOnceKey = 'sync.fullResyncOnceDone';

  Timer? _timer;
  bool _running = false;

  @override
  SyncState build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen<SyncSettings>(
      syncSettingsProvider,
      (_, next) => _schedule(next.intervalMinutes),
    );
    _schedule(ref.read(syncSettingsProvider).intervalMinutes);
    return const SyncState();
  }

  void _schedule(int minutes) {
    _timer?.cancel();
    _timer = minutes > 0
        ? Timer.periodic(Duration(minutes: minutes), (_) => syncNow())
        : null;
  }

  Future<void> syncNow({bool fullResync = false}) async {
    if (_running) return;
    final settings = ref.read(syncSettingsProvider);
    final lastSyncAt = state.lastSyncAt;
    if (!settings.isConfigured) {
      state = SyncState(
        phase: SyncPhase.error,
        lastSyncAt: lastSyncAt,
        error: SyncErrorCode.notConfigured,
      );
      return;
    }
    _running = true;
    state = SyncState(phase: SyncPhase.running, lastSyncAt: lastSyncAt);
    final prefs = ref.read(sharedPreferencesProvider);
    final oneTimeRepair = !(prefs.getBool(_fullResyncOnceKey) ?? false);
    final needsFullResync = fullResync || oneTimeRepair;
    try {
      final result = await ref
          .read(syncServiceProvider)
          .sync(
            baseUrl: settings.baseUrl,
            token: settings.token,
            fullResync: needsFullResync,
          );
      if (needsFullResync) {
        await prefs.setBool(_fullResyncOnceKey, true);
      }
      await prefs.setInt(syncLastOkAtKey, result.finishedAt.millisecondsSinceEpoch);
      state = SyncState(
        phase: SyncPhase.ok,
        lastSyncAt: result.finishedAt,
        sent: result.sent,
        received: result.received,
      );
    } on SyncException catch (error) {
      state = SyncState(
        phase: SyncPhase.error,
        lastSyncAt: lastSyncAt,
        error: error.code,
      );
    } catch (_) {
      state = SyncState(
        phase: SyncPhase.error,
        lastSyncAt: lastSyncAt,
        error: SyncErrorCode.unknown,
      );
    } finally {
      _running = false;
    }
  }
}
