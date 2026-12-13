import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/checkin/data/day_entry_repository.dart';

final dayEntryRepositoryProvider = Provider<DayEntryRepository>((ref) {
  return DayEntryRepository(ref.watch(appDatabaseProvider));
});

final dayEntriesStreamProvider = StreamProvider<List<DayEntry>>(
  (ref) => ref.watch(dayEntryRepositoryProvider).watchEntries(),
);
