import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:uuid/uuid.dart';

class GoalRepository implements Syncable {
  GoalRepository(this._db, {this.hooks});

  final AppDatabase _db;

  /// Локальные XP за действия пользователя; в тестах не передаётся.
  final XpHooks? hooks;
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
    String icon = 'flag',
    String category = 'year',
    int color = 0xFF7C9BFF,
    List<DocumentBlock> blocks = const [],
  }) async {
    _validateTarget(target);
    final now = DateTime.now();
    await _db
        .into(_db.goals)
        .insert(
          GoalsCompanion.insert(
            id: _uuid.v4(),
            title: title,
            description: Value(description),
            icon: Value(icon),
            category: Value(category),
            color: Value(color),
            target: Value(target),
            unit: Value(unit),
            dueDay: Value(dueDay),
            blocksJson: Value(
              blocks.isEmpty ? null : encodeDocumentBlocks(blocks),
            ),
            changedAt: Value(now.millisecondsSinceEpoch),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> updateGoal(
    String id, {
    required String title,
    required String description,
    required double target,
    required String unit,
    required String? dueDay,
    required String icon,
    required int color,
    String? category,
    List<DocumentBlock>? blocks,
  }) async {
    _validateTarget(target);
    final goal = await (_db.select(
      _db.goals,
    )..where((goal) => goal.id.equals(id))).getSingleOrNull();
    if (goal == null) return;

    final now = DateTime.now();
    await (_db.update(_db.goals)..where((goal) => goal.id.equals(id))).write(
      GoalsCompanion(
        title: Value(title),
        description: Value(description),
        icon: Value(icon),
        color: Value(color),
        progress: Value(goal.progress.clamp(0.0, target)),
        target: Value(target),
        unit: Value(unit),
        category: category == null ? const Value.absent() : Value(category),
        dueDay: Value(dueDay),
        blocksJson: blocks == null
            ? const Value.absent()
            : Value(encodeDocumentBlocks(blocks)),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateProgress(String id, double progress) async {
    final goal = await _byId(id);
    if (goal == null) return;

    final clamped = progress.clamp(0.0, goal.target);
    final now = DateTime.now();
    await (_db.update(_db.goals)..where((goal) => goal.id.equals(id))).write(
      GoalsCompanion(
        progress: Value(clamped),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
    // Пересечение границы цели учитывается как выполнение/возврат цели.
    final wasReached = goal.progress >= goal.target;
    final reached = clamped >= goal.target;
    if (!wasReached && reached) {
      await hooks?.record('goal', id);
    } else if (wasReached && !reached) {
      await hooks?.record('goal', id, undo: true);
    }
  }

  /// Галочка выполнения цели прямо в карточке: отметка доводит прогресс
  /// до максимума, снятие возвращает на один шаг ниже — цель покидает
  /// архив и снова становится активной. XP начисляется в updateProgress
  /// при пересечении границы цели.
  Future<void> setCompleted(String id, bool completed) async {
    final goal = await _byId(id);
    if (goal == null) return;
    final step = goalStep(goal);
    final progress = completed
        ? goal.target
        : goal.progress >= goal.target
        ? (goal.target - step).clamp(0.0, goal.target)
        : goal.progress;
    await updateProgress(id, progress);
  }

  /// Отмечает этап (пункт-«todo» из блокнота плана) выполненным.
  Future<void> setMilestoneDone(String id, String blockId, bool done) async {
    await _updateBlocks(
      id,
      (blocks) => withMilestoneDone(blocks, blockId, done),
    );
    await hooks?.record('milestone', blockId, undo: !done);
  }

  /// Ставит или убирает дату этапа (`YYYY-MM-DD`).
  Future<void> setMilestoneDate(String id, String blockId, String? dueDay) {
    return _updateBlocks(
      id,
      (blocks) => withMilestoneDueDay(blocks, blockId, dueDay),
    );
  }

  Future<void> _updateBlocks(
    String id,
    List<DocumentBlock> Function(List<DocumentBlock> blocks) transform,
  ) async {
    final goal = await _byId(id);
    final json = goal?.blocksJson;
    if (goal == null || json == null) return;
    final next = transform(decodeDocumentBlocks(json));
    final now = DateTime.now();
    await (_db.update(_db.goals)..where((goal) => goal.id.equals(id))).write(
      GoalsCompanion(
        blocksJson: Value(encodeDocumentBlocks(next)),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<Goal?> _byId(String id) async {
    return await (_db.select(
      _db.goals,
    )..where((goal) => goal.id.equals(id))).getSingleOrNull();
  }

  void _validateTarget(double target) {
    if (!target.isFinite || target <= 0) {
      throw ArgumentError.value(target, 'target', 'Must be greater than zero');
    }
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

  /// Откатывает удаление цели.
  Future<void> restoreGoal(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.goals)..where((goal) => goal.id.equals(id))).write(
      GoalsCompanion(
        deletedAt: const Value(null),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final rows = await (_db.select(
      _db.goals,
    )..where((goal) => goal.changedAt.isBiggerThanValue(sinceMs))).get();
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
            'category': goal.category,
            'dueDay': goal.dueDay,
            'blocksJson': goal.blocksJson,
            'createdAt': goal.createdAt.millisecondsSinceEpoch,
          },
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table != 'goals') continue;
        final existing = await (_db.select(
          _db.goals,
        )..where((goal) => goal.id.equals(change.id))).getSingleOrNull();
        if (existing != null && existing.changedAt >= change.changedAt) {
          continue;
        }
        final data = change.data;
        final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
        final createdAtMs = (data['createdAt'] as num?)?.toInt();
        final createdAt = createdAtMs == null
            ? existing?.createdAt ?? changedAt
            : DateTime.fromMillisecondsSinceEpoch(createdAtMs);
        await _db
            .into(_db.goals)
            .insertOnConflictUpdate(
              GoalsCompanion(
                id: Value(change.id),
                title: Value(data['title'] as String),
                description: Value((data['description'] as String?) ?? ''),
                icon: Value((data['icon'] as String?) ?? 'flag'),
                color: Value(data['color'] as int? ?? 0xFF7C9BFF),
                progress: Value((data['progress'] as num?)?.toDouble() ?? 0),
                target: Value((data['target'] as num?)?.toDouble() ?? 100),
                unit: Value((data['unit'] as String?) ?? '%'),
                category: Value(
                  (data['category'] as String?) ?? existing?.category ?? 'year',
                ),
                dueDay: Value(data['dueDay'] as String?),
                blocksJson: Value(
                  data.containsKey('blocksJson')
                      ? data['blocksJson'] as String?
                      : existing?.blocksJson,
                ),
                createdAt: Value(createdAt),
                changedAt: Value(change.changedAt),
                updatedAt: Value(changedAt),
                deletedAt: Value(change.deleted ? changedAt : null),
              ),
            );
      }
    });
  }
}
