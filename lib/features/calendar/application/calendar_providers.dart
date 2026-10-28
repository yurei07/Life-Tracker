import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/calendar/data/calendar_repository.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  return CalendarRepository(ref.watch(appDatabaseProvider));
});

final calendarEventsStreamProvider = StreamProvider<List<CalendarEvent>>((ref) {
  return ref.watch(calendarRepositoryProvider).watchEvents();
});

final calendarEventsByDateProvider =
    StreamProvider.family<List<CalendarEvent>, String>((ref, date) {
      return ref.watch(calendarRepositoryProvider).watchByDate(date);
    });
