// Чистый отбор повестки дня для календаря: день + поиск + важность,
// стабильная сортировка. Используется и мобильной, и ПК-раскладкой.
import 'package:life_tracker/data/database/app_database.dart';

int priorityRank(String priority) {
  return switch (priority) {
    'high' => 0,
    'low' => 2,
    _ => 1,
  };
}

List<CalendarEvent> selectDayEvents(
  List<CalendarEvent> events,
  String day, {
  String query = '',
  String priority = 'all',
}) {
  final q = query.toLowerCase().trim();
  bool matches(String text) => q.isEmpty || text.toLowerCase().contains(q);
  return events
      .where(
        (event) =>
            event.date == day &&
            event.deletedAt == null &&
            (matches(event.title) || matches(event.body)) &&
            (priority == 'all' || event.priority == priority),
      )
      .toList()
    ..sort((a, b) {
      final at = a.time ?? '99:99';
      final bt = b.time ?? '99:99';
      return at.compareTo(bt);
    });
}

List<Task> selectDayTasks(
  List<Task> tasks,
  String day, {
  String query = '',
  String priority = 'all',
}) {
  final q = query.toLowerCase().trim();
  bool matches(String text) => q.isEmpty || text.toLowerCase().contains(q);
  return tasks
      .where(
        (task) =>
            task.dueDay == day &&
            task.deletedAt == null &&
            matches(task.title) &&
            (priority == 'all' || task.priority == priority),
      )
      .toList()
    ..sort((a, b) {
      final done = a.done == b.done ? 0 : (a.done ? 1 : -1);
      if (done != 0) return done;
      return priorityRank(a.priority).compareTo(priorityRank(b.priority));
    });
}