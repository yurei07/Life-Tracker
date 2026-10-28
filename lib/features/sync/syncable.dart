import 'package:life_tracker/features/sync/sync_change.dart';

abstract interface class Syncable {
  Future<List<SyncChange>> changesSince(int sinceMs);

  Future<void> applyChanges(List<SyncChange> changes);
}
