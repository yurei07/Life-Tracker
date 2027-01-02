import 'dart:math' as math;
import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';

Goal _goal(
  String id, {
  String title = '',
  double progress = 0,
  double target = 100,
}) {
  return Goal(
    id: id,
    title: title.isEmpty ? id : title,
    description: '',
    icon: 'flag',
    color: 0xFF7C9BFF,
    progress: progress,
    target: target,
    unit: '%',
    category: 'year',
    changedAt: 0,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );
}

Task _task(String id, {String? goalId, String tags = '', bool done = false}) {
  return Task(
    id: id,
    title: id,
    notes: '',
    priority: 'medium',
    tags: tags,
    color: 0xFF6D9BFF,
    pinned: false,
    reminderMinutes: -2,
    reminderRepeat: 'once',
    changedAt: 0,
    goalId: goalId,
    done: done,
    updatedAt: DateTime(2026, 12, 1),
  );
}

Note _note(
  String id, {
  String title = '',
  String body = '',
  String tags = '',
  String? linkedGoalId,
  String? linkedTaskId,
  String? blocksJson,
}) {
  return Note(
    id: id,
    title: title,
    body: body,
    tags: tags,
    pinned: false,
    blocksJson: blocksJson,
    linkedGoalId: linkedGoalId,
    linkedTaskId: linkedTaskId,
    icon: 'sticky_note_2',
    folder: 'ideas',
    changedAt: 0,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );
}

Habit _habit(String id, {String name = ''}) {
  return Habit(
    id: id,
    name: name.isEmpty ? id : name,
    kind: HabitKind.check,
    target: 1,
    unit: '',
    difficulty: 'norm',
    scheduleKind: ScheduleKind.daily,
    weekdays: 127,
    timesPerWeek: 3,
    color: 0xFF000000,
    createdDay: '2026-11-01',
    description: '',
    folder: 'personal',
    changedAt: 0,
    updatedAt: DateTime(2026, 11, 1),
  );
}

void main() {
  test('привязки: задача к цели, заметка к цели и задаче', () {
    final graph = buildRelationsGraph(
      goals: [_goal('g1')],
      tasks: [
        _task('t1', goalId: 'g1'),
        _task('t2'),
      ],
      habits: const [],
      notes: [
        _note('n1', linkedGoalId: 'g1'),
        _note('n2', linkedTaskId: 't1'),
      ],
    );

    final kinds = graph.edges.map((edge) => '${edge.from}>${edge.to}').toSet();
    expect(kinds, contains('goal:g1>task:t1'));
    expect(kinds, contains('goal:g1>note:n1'));
    expect(kinds, contains('task:t1>note:n2'));
    // Все связи — привязки.
    expect(
      graph.edges.every((edge) => edge.kind == GraphEdgeKind.binding),
      isTrue,
    );
    // У цели две прямые связи (задача и заметка), t2 без связей
    // в граф не попал.
    final goal = graph.nodeById('goal:g1')!;
    expect(goal.links, 2);
    expect(goal.isHub, isFalse);
    expect(graph.nodeById('task:t2'), isNull);
    // Активная цель подсвечена красным.
    expect(goal.highlight, isTrue);
  });

  test('общие теги соединяют задачи и заметки через узел-тег', () {
    final graph = buildRelationsGraph(
      goals: const [],
      tasks: [
        _task('t1', tags: 'учёба'),
        _task('t2', tags: 'учёба, дом'),
      ],
      habits: const [],
      notes: [_note('n1', tags: 'дом')],
    );

    final tagStudy = graph.nodeById('tag:учёба');
    expect(tagStudy, isNotNull);
    expect(tagStudy!.label, '#учёба');
    expect(tagStudy.kind, GraphNodeKind.tag);

    final ids = graph.edges.map((edge) => '${edge.from}>${edge.to}').toSet();
    expect(ids, containsAll(['tag:учёба>task:t1', 'tag:учёба>task:t2']));
    expect(ids, contains('tag:дом>task:t2'));
    expect(ids, contains('tag:дом>note:n1'));
    // Уникальный тег без пары не появляется.
    expect(graph.nodeById('tag:одиночный'), isNull);
  });

  test('упоминания [[...]] тянут заметку к цели, привычке и заметке', () {
    final graph = buildRelationsGraph(
      goals: [_goal('g1', title: 'Марафон')],
      tasks: const [],
      habits: [_habit('h1', name: 'Читать')],
      notes: [
        _note('n1', title: 'План', body: 'См. [[Марафон]] и [[Читать]]'),
        _note('n2', title: 'Отчёт', body: 'Продолжение [[План]]'),
      ],
    );

    final ids = graph.edges.map((edge) => '${edge.from}>${edge.to}').toSet();
    expect(ids, contains('note:n1>goal:g1'));
    expect(ids, contains('note:n1>habit:h1'));
    expect(ids, contains('note:n2>note:n1'));
    expect(
      graph.edges.where((edge) => edge.kind == GraphEdgeKind.mention).length,
      3,
    );
  });

  test('цель всегда в графе; завершённая — без акцента', () {
    final graph = buildRelationsGraph(
      goals: [_goal('active'), _goal('done', progress: 100, target: 100)],
      tasks: const [],
      habits: const [],
      notes: const [],
    );

    expect(graph.nodeById('goal:active')!.highlight, isTrue);
    expect(graph.nodeById('goal:done')!.highlight, isFalse);
  });

  test('раскладка: позиции всех узлов внутри холста, хаб в центре', () {
    final goals = [_goal('g1'), _goal('g2')];
    final graph = buildRelationsGraph(
      goals: goals,
      tasks: [
        _task('t1', goalId: 'g1'),
        _task('t2', goalId: 'g1'),
        _task('t3', goalId: 'g2'),
      ],
      habits: [_habit('h1')],
      notes: [_note('n1', linkedGoalId: 'g2')],
    );
    const size = Size(600, 600);
    final positions = graphLayout(graph, size);

    expect(positions.keys.length, graph.nodes.length);
    for (final node in graph.nodes) {
      final pos = positions[node.id]!;
      expect(pos.dx, inInclusiveRange(0, size.width));
      expect(pos.dy, inInclusiveRange(0, size.height));
    }
    // g1 — самый связный узел, стоит в центре холста.
    final hub = positions['goal:g1']!;
    expect((hub.dx - size.width / 2).abs(), lessThan(1));
    expect((hub.dy - size.height / 2).abs(), lessThan(1));
    // Узлы не слипаются в одну точку.
    final t1 = positions['task:t1']!;
    final t2 = positions['task:t2']!;
    expect((t1 - t2).distance, greaterThan(1));
  });

  test('широкая раскладка растягивается на всю ширину области', () {
    final graph = buildRelationsGraph(
      goals: [_goal('g1'), _goal('g2'), _goal('g3')],
      tasks: [
        _task('t1', goalId: 'g1'),
        _task('t2', goalId: 'g1'),
        _task('t3', goalId: 'g1'),
        _task('t4', goalId: 'g2'),
        _task('t5', goalId: 'g3'),
      ],
      habits: const [],
      notes: const [],
    );
    const size = Size(420, 210);
    const bounds = Rect.fromLTRB(44, 14, 376, 182);
    final positions = graphLayout(graph, size, bounds: bounds);

    expect(positions.keys.length, graph.nodes.length);
    for (final node in graph.nodes) {
      final pos = positions[node.id]!;
      expect(pos.dx, inInclusiveRange(bounds.left, bounds.right));
      expect(pos.dy, inInclusiveRange(bounds.top, bounds.bottom));
    }
    final xs = positions.values.map((pos) => pos.dx);
    final ys = positions.values.map((pos) => pos.dy);
    final xSpread = xs.reduce(math.max) - xs.reduce(math.min);
    final ySpread = ys.reduce(math.max) - ys.reduce(math.min);
    // Эллиптические кольца занимают ширину области, а не сжимаются в квадрат.
    expect(xSpread, greaterThan(bounds.width * 0.65));
    expect(xSpread, greaterThan(ySpread * 1.5));
  });

  test('пустой граф: без данных нет ни узлов, ни связей', () {
    final graph = buildRelationsGraph(
      goals: const [],
      tasks: const [],
      habits: const [],
      notes: const [],
    );
    expect(graph.nodes, isEmpty);
    expect(graph.edges, isEmpty);
    expect(graphLayout(graph, const Size(900, 860)), isEmpty);
  });
}
