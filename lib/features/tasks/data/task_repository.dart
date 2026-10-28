import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:uuid/uuid.dart';

class TaskRepository implements Syncable {
  TaskRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Task>> watchTasks() {
    final query = _db.select(_db.tasks)
      ..where((task) => task.deletedAt.isNull())
      ..orderBy([
        (task) => OrderingTerm.asc(task.done),
        (task) => OrderingTerm.asc(task.dueDay),
      ]);
    return query.watch();
  }

  Future<void> addTask(
    String title, {
    String? dueDay,
    String? dueTime,
    String priority = 'medium',
  }) async {
    final now = DateTime.now();
    await _db.into(_db.tasks).insert(
          TasksCompanion.insert(
            id: _uuid.v4(),
            title: title,
            dueDay: Value(dueDay),
            dueTime: Value(dueTime),
            priority: Value(priority),
            tags: const Value(''),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
          ),
        );
  }

  Future<void> setDone(String id, bool done) async {
    final now = DateTime.now();
    await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
      TasksCompanion(
        done: Value(done),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteTask(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
      TasksCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final rows = await (_db.select(
      _db.tasks,
    )..where((task) => task.changedAt.isBiggerThanValue(sinceMs))).get();
    return [
      for (final task in rows)
        SyncChange(
          table: 'tasks',
          id: task.id,
          changedAt: task.changedAt,
          deleted: task.deletedAt != null,
          data: {
            'id': task.id,
            'title': task.title,
            'dueDay': task.dueDay,
            'done': task.done,
          },
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table != 'tasks') continue;
        final existing = await (_db.select(
          _db.tasks,
        )..where((task) => task.id.equals(change.id))).getSingleOrNull();
        if (existing != null && existing.changedAt >= change.changedAt) {
          continue;
        }

        final data = change.data;
        final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
        await _db
            .into(_db.tasks)
            .insertOnConflictUpdate(
              TasksCompanion(
                id: Value(change.id),
                title: Value(data['title'] as String),
                dueDay: Value(data['dueDay'] as String?),
                done: Value(data['done'] as bool),
                changedAt: Value(change.changedAt),
                updatedAt: Value(changedAt),
                deletedAt: Value(change.deleted ? changedAt : null),
              ),
            );
      }
    });
  }
}
