import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/calendar/domain/day_agenda.dart';

CalendarEvent _event(
  String id, {
  String day = '2026-12-14',
  String? time,
  String priority = 'medium',
  String body = '',
  DateTime? deletedAt,
}) {
  return CalendarEvent(
    id: id,
    title: id,
    body: body,
    date: day,
    time: time,
    reminderMinutes: -2,
    reminderRepeat: 'once',
    priority: priority,
    color: 0xFF6D9BFF,
    changedAt: 0,
    updatedAt: DateTime(2026, 12, 14),
    deletedAt: deletedAt,
  );
}

Task _task(
  String id, {
  String? dueDay = '2026-12-14',
  bool done = false,
  String priority = 'medium',
  DateTime? deletedAt,
}) {
  return Task(
    id: id,
    title: id,
    notes: '',
    priority: priority,
    tags: '',
    color: 0xFF6D9BFF,
    pinned: false,
    done: done,
    dueDay: dueDay,
    reminderMinutes: -2,
    reminderRepeat: 'once',
    changedAt: 0,
    updatedAt: DateTime(2026, 12, 14),
    deletedAt: deletedAt,
  );
}

void main() {
  test('события дня: только выбранный день, сортировка по времени, без времени в конце', () {
    final events = [
      _event('вечер', time: '18:00'),
      _event('без времени'),
      _event('утро', time: '09:00'),
      _event('чужой день', day: '2026-12-15'),
      _event('удалённое', deletedAt: DateTime(2026, 12, 14)),
    ];
    final selected = selectDayEvents(events, '2026-12-14');
    expect(selected.map((e) => e.id), ['утро', 'вечер', 'без времени']);
  });

  test('события дня: поиск по заголовку и описанию, фильтр важности', () {
    final events = [
      _event('Спортзал', body: 'ноги', priority: 'high'),
      _event('Врач', priority: 'low'),
      _event('Прогулка', body: 'парк', priority: 'high'),
    ];
    expect(
      selectDayEvents(events, '2026-12-14', query: 'парк').map((e) => e.id),
      ['Прогулка'],
    );
    expect(
      selectDayEvents(events, '2026-12-14', priority: 'high').map((e) => e.id),
      ['Спортзал', 'Прогулка'],
    );
  });

  test('задачи дня: незакрытые выше, затем важность; удалённые и чужие дни скрыты', () {
    final tasks = [
      _task('закрытая высокая', done: true, priority: 'high'),
      _task('низкая', priority: 'low'),
      _task('высокая', priority: 'high'),
      _task('средняя'),
      _task('без срока', dueDay: null),
      _task('удалённая', deletedAt: DateTime(2026, 12, 14)),
    ];
    final selected = selectDayTasks(tasks, '2026-12-14');
    expect(
      selected.map((t) => t.id),
      ['высокая', 'средняя', 'низкая', 'закрытая высокая'],
    );
  });

  test('задачи дня: поиск и фильтр важности', () {
    final tasks = [
      _task('Отчёт', priority: 'high'),
      _task('Позвонить', priority: 'low'),
    ];
    expect(
      selectDayTasks(tasks, '2026-12-14', query: 'отч').map((t) => t.id),
      ['Отчёт'],
    );
    expect(
      selectDayTasks(tasks, '2026-12-14', priority: 'low').map((t) => t.id),
      ['Позвонить'],
    );
  });
}