import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:uuid/uuid.dart';

class GoalRepository implements Syncable {
  GoalRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Goal>> watchGoals() {
    final query = _db.select(_db.goals)
      ..where((goal) => goal.deletedAt.isNull())
      ..orderBy([(goal) => OrderingTerm.asc(goal.createdAt)]);
    return query.watch();
  }

  Future<void> addGoal({
    required String title,
    String description = '',
    double target = 100,
    String unit = '%',
    String? dueDay,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.goals).insert(
          GoalsCompanion.insert(
            id: _uuid.v4(),
            title: title,
            description: Value(description),
            target: Value(target),
            unit: Value(unit),
            dueDay: Value(dueDay),
            changedAt: Value(now.millisecondsSinceEpoch),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> updateProgress(String id, double progress) async {
    final now = DateTime.now();
    await (_db.update(_db.goals)..where((goal) => goal.id.equals(id))).write(
      GoalsCompanion(
        progress: Value(progress.clamp(0, 999)),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteGoal(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.goals)..where((goal) => goal.id.equals(id))).write(
      GoalsCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final rows = await (_db.select(_db.goals)
          ..where((goal) => goal.changedAt.isBiggerThanValue(sinceMs)))
        .get();
    return [
      for (final goal in rows)
        SyncChange(
          table: 'goals',
          id: goal.id,
          changedAt: goal.changedAt,
          deleted: goal.deletedAt != null,
          data: {
            'id': goal.id,
            'title': goal.title,
            'description': goal.description,
            'icon': goal.icon,
            'color': goal.color,
            'progress': goal.progress,
            'target': goal.target,
            'unit': goal.unit,
            'dueDay': goal.dueDay,
          },
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table != 'goals') continue;
        final existing = await (_db.select(_db.goals)
              ..where((goal) => goal.id.equals(change.id)))
            .getSingleOrNull();
        if (existing != null && existing.changedAt >= change.changedAt) {
          continue;
        }
        final data = change.data;
        final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
        await _db.into(_db.goals).insertOnConflictUpdate(
              GoalsCompanion(
                id: Value(change.id),
                title: Value(data['title'] as String),
                description: Value((data['description'] as String?) ?? ''),
                icon: Value((data['icon'] as String?) ?? 'flag'),
                color: Value(data['color'] as int? ?? 0xFF7C9BFF),
                progress: Value((data['progress'] as num?)?.toDouble() ?? 0),
                target: Value((data['target'] as num?)?.toDouble() ?? 100),
                unit: Value((data['unit'] as String?) ?? '%'),
                dueDay: Value(data['dueDay'] as String?),
                createdAt: Value(existing?.createdAt ?? changedAt),
                changedAt: Value(change.changedAt),
                updatedAt: Value(changedAt),
                deletedAt: Value(change.deleted ? changedAt : null),
              ),
            );
      }
    });
  }
}
