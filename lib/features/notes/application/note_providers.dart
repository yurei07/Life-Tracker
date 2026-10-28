import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository(ref.watch(appDatabaseProvider));
});

final notesStreamProvider = StreamProvider<List<Note>>((ref) {
  return ref.watch(noteRepositoryProvider).watchNotes();
});
