import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:uuid/uuid.dart';

class NoteRepository implements Syncable {
  NoteRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Note>> watchNotes() {
    final query = _db.select(_db.notes)
      ..where((note) => note.deletedAt.isNull())
      ..orderBy([
        (note) => OrderingTerm.desc(note.pinned),
        (note) => OrderingTerm.desc(note.updatedAt),
      ]);
    return query.watch();
  }

  Future<void> addNote({
    required String title,
    required String body,
    String? photoId,
    List<DocumentBlock>? blocks,
    List<String>? tags,
    String icon = 'sticky_note_2',
    String folder = 'ideas',
    String? linkedGoalId,
    String? linkedTaskId,
  }) async {
    final now = DateTime.now();
    await _db
        .into(_db.notes)
        .insert(
          NotesCompanion.insert(
            id: _uuid.v4(),
            title: Value(title),
            body: Value(blocks == null ? body : documentPlainText(blocks)),
            photoId: Value(photoId),
            blocksJson: Value(
              blocks == null ? null : encodeDocumentBlocks(blocks),
            ),
            tags: Value(normalizeNoteTags(tags ?? const [])),
            icon: Value(icon),
            folder: Value(folder),
            linkedGoalId: Value(linkedGoalId),
            linkedTaskId: Value(linkedTaskId),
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
    List<DocumentBlock>? blocks,
    List<String>? tags,
    String? icon,
    String? folder,
    String? linkedGoalId,
    String? linkedTaskId,
  }) async {
    final now = DateTime.now();
    await (_db.update(_db.notes)..where((note) => note.id.equals(id))).write(
      NotesCompanion(
        title: Value(title),
        body: Value(blocks == null ? body : documentPlainText(blocks)),
        photoId: Value(photoId),
        blocksJson: blocks == null
            ? const Value.absent()
            : Value(encodeDocumentBlocks(blocks)),
        tags: tags == null
            ? const Value.absent()
            : Value(normalizeNoteTags(tags)),
        icon: icon == null ? const Value.absent() : Value(icon),
        folder: folder == null ? const Value.absent() : Value(folder),
        linkedGoalId: Value(linkedGoalId),
        linkedTaskId: Value(linkedTaskId),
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

  /// Откатывает удаление заметки.
  Future<void> restoreNote(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.notes)..where((note) => note.id.equals(id))).write(
      NotesCompanion(
        deletedAt: const Value(null),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setNotePinned(String id, bool pinned) async {
    final now = DateTime.now();
    await (_db.update(_db.notes)..where((note) => note.id.equals(id))).write(
      NotesCompanion(
        pinned: Value(pinned),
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
            'blocksJson': note.blocksJson,
            'tags': note.tags,
            'icon': note.icon,
            'folder': note.folder,
            'pinned': note.pinned,
            'linkedGoalId': note.linkedGoalId,
            'linkedTaskId': note.linkedTaskId,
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
                title: Value(data['title'] as String? ?? existing?.title ?? ''),
                body: Value(data['body'] as String? ?? existing?.body ?? ''),
                photoId: Value(data['photoId'] as String?),
                blocksJson: Value(
                  data.containsKey('blocksJson')
                      ? data['blocksJson'] as String?
                      : existing?.blocksJson,
                ),
                tags: Value(data['tags'] as String? ?? existing?.tags ?? ''),
                icon: Value(
                  data['icon'] as String? ?? existing?.icon ?? 'sticky_note_2',
                ),
                folder: Value(
                  data['folder'] as String? ?? existing?.folder ?? 'ideas',
                ),
                pinned: Value(
                  data['pinned'] as bool? ?? existing?.pinned ?? false,
                ),
                linkedGoalId: Value(
                  data.containsKey('linkedGoalId')
                      ? data['linkedGoalId'] as String?
                      : existing?.linkedGoalId,
                ),
                linkedTaskId: Value(
                  data.containsKey('linkedTaskId')
                      ? data['linkedTaskId'] as String?
                      : existing?.linkedTaskId,
                ),
                createdAt: Value(
                  data['createdAt'] is int
                      ? DateTime.fromMillisecondsSinceEpoch(
                          data['createdAt'] as int,
                        )
                      : existing?.createdAt ?? changedAt,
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

String normalizeNoteTags(Iterable<String> tags) {
  final normalized = <String>{};
  for (final raw in tags) {
    for (final part in raw.split(',')) {
      final tag = part.trim().replaceFirst(RegExp(r'^#+'), '');
      if (tag.isNotEmpty) normalized.add(tag);
    }
  }
  return normalized.join(',');
}

List<String> noteTags(Note note) {
  if (note.tags.isEmpty) return const [];
  return note.tags.split(',').where((tag) => tag.isNotEmpty).toList();
}
