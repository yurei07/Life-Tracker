import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:uuid/uuid.dart';

class NoteRepository implements Syncable {
  NoteRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Note>> watchNotes() {
    final query = _db.select(_db.notes)
      ..where((note) => note.deletedAt.isNull())
      ..orderBy([(note) => OrderingTerm.desc(note.createdAt)]);
    return query.watch();
  }

  Future<void> addNote({
    required String title,
    required String body,
    String? photoId,
  }) async {
    final now = DateTime.now();
    await _db
        .into(_db.notes)
        .insert(
          NotesCompanion.insert(
            id: _uuid.v4(),
            title: Value(title),
            body: Value(body),
            photoId: Value(photoId),
            changedAt: Value(now.millisecondsSinceEpoch),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> updateNote(
    String id, {
    required String title,
    required String body,
    required String? photoId,
  }) async {
    final now = DateTime.now();
    await (_db.update(_db.notes)..where((note) => note.id.equals(id))).write(
      NotesCompanion(
        title: Value(title),
        body: Value(body),
        photoId: Value(photoId),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteNote(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.notes)..where((note) => note.id.equals(id))).write(
      NotesCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final rows = await (_db.select(
      _db.notes,
    )..where((note) => note.changedAt.isBiggerThanValue(sinceMs))).get();
    return [
      for (final note in rows)
        SyncChange(
          table: 'notes',
          id: note.id,
          changedAt: note.changedAt,
          deleted: note.deletedAt != null,
          data: {
            'id': note.id,
            'title': note.title,
            'body': note.body,
            'photoId': note.photoId,
            'createdAt': note.createdAt.millisecondsSinceEpoch,
          },
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table != 'notes') continue;
        final existing = await (_db.select(
          _db.notes,
        )..where((note) => note.id.equals(change.id))).getSingleOrNull();
        if (existing != null && existing.changedAt >= change.changedAt) {
          continue;
        }

        final data = change.data;
        final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
        await _db
            .into(_db.notes)
            .insertOnConflictUpdate(
              NotesCompanion(
                id: Value(change.id),
                title: Value(data['title'] as String),
                body: Value(data['body'] as String),
                photoId: Value(data['photoId'] as String?),
                createdAt: Value(
                  DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int),
                ),
                changedAt: Value(change.changedAt),
                updatedAt: Value(changedAt),
                deletedAt: Value(change.deleted ? changedAt : null),
              ),
            );
      }
    });
  }
}
