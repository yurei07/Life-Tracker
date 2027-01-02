import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/shared/document/document_block.dart';

enum GraphNodeKind { goal, task, habit, note, tag }

enum GraphEdgeKind { binding, tag, mention }

class GraphNode {
  const GraphNode({
    required this.id,
    required this.kind,
    required this.label,
    required this.links,
    required this.highlight,
  });

  /// `goal:<id>` | `task:<id>` | `habit:<id>` | `note:<id>` | `tag:<name>`
  final String id;
  final GraphNodeKind kind;
  final String label;

  /// Число связей — задают размер узла; хабы крупнее.
  final int links;

  /// Активная цель или главный хаб — красный акцент.
  final bool highlight;

  bool get isHub => links >= 3;
}

class GraphEdge {
  const GraphEdge({required this.from, required this.to, required this.kind});

  final String from;
  final String to;
  final GraphEdgeKind kind;
}

class RelationsGraph {
  const RelationsGraph({required this.nodes, required this.edges});

  final List<GraphNode> nodes;
  final List<GraphEdge> edges;

  GraphNode? nodeById(String id) {
    for (final node in nodes) {
      if (node.id == id) return node;
    }
    return null;
  }
}

RelationsGraph buildRelationsGraph({
  required List<Goal> goals,
  required List<Task> tasks,
  required List<Habit> habits,
  required List<Note> notes,
}) {
  final edges = <GraphEdge>[];
  final present = <String>{};

  void bind(String from, String to, GraphEdgeKind kind) {
    edges.add(GraphEdge(from: from, to: to, kind: kind));
    present.add(from);
    present.add(to);
  }

  // Привязки: задача → цель, заметка → цель, заметка → задача.
  for (final task in tasks) {
    if (task.deletedAt != null) continue;
    final goalId = task.goalId;
    if (goalId == null) continue;
    bind('goal:$goalId', 'task:${task.id}', GraphEdgeKind.binding);
  }
  for (final note in notes) {
    if (note.deletedAt != null) continue;
    final goalId = note.linkedGoalId;
    if (goalId != null) {
      bind('goal:$goalId', 'note:${note.id}', GraphEdgeKind.binding);
    }
    final taskId = note.linkedTaskId;
    if (taskId != null) {
      bind('task:$taskId', 'note:${note.id}', GraphEdgeKind.binding);
    }
  }

  // Общие теги: узел-тег соединяет задачи и заметки с одинаковым тегом.
  final tagHolders = <String, List<String>>{};
  void addTag(String tag, String holder) {
    if (tag.isEmpty) return;
    tagHolders.putIfAbsent(tag, () => []).add(holder);
  }

  for (final task in tasks) {
    if (task.deletedAt != null) continue;
    for (final tag in task.tags.split(',')) {
      addTag(tag.trim().toLowerCase(), 'task:${task.id}');
    }
  }
  for (final note in notes) {
    if (note.deletedAt != null) continue;
    for (final tag in noteTags(note)) {
      addTag(tag.toLowerCase(), 'note:${note.id}');
    }
  }
  for (final entry in tagHolders.entries) {
    final holders = entry.value.toSet().toList();
    if (holders.length < 2) continue;
    for (final holder in holders) {
      bind('tag:${entry.key}', holder, GraphEdgeKind.tag);
    }
  }

  // Упоминания [[...]] в заметках: заметки, цели и привычки с таким
  // названием/заголовком.
  final byTitle = <String, List<String>>{};
  void addTitle(String title, String id) {
    if (title.trim().isEmpty) return;
    byTitle.putIfAbsent(title.trim().toLowerCase(), () => []).add(id);
  }

  for (final note in notes) {
    addTitle(note.title, 'note:${note.id}');
  }
  for (final goal in goals) {
    addTitle(goal.title, 'goal:${goal.id}');
  }
  for (final habit in habits) {
    addTitle(habit.name, 'habit:${habit.id}');
  }
  for (final note in notes) {
    final source = note.blocksJson == null || note.blocksJson!.isEmpty
        ? note.body
        : '${note.body} ${documentPlainText(decodeDocumentBlocks(note.blocksJson))}';
    for (final link in extractWikiLinks(source)) {
      final targets = byTitle[link.toLowerCase()] ?? const [];
      for (final target in targets) {
        if (target == 'note:${note.id}') continue;
        bind('note:${note.id}', target, GraphEdgeKind.mention);
      }
    }
  }

  // Степени узлов.
  final degree = <String, int>{};
  for (final edge in edges) {
    degree[edge.from] = (degree[edge.from] ?? 0) + 1;
    degree[edge.to] = (degree[edge.to] ?? 0) + 1;
  }
  var maxDegree = 0;
  for (final value in degree.values) {
    if (value > maxDegree) maxDegree = value;
  }

  final nodes = <GraphNode>[];
  void addNode(
    String id,
    GraphNodeKind kind,
    String label, {
    bool active = true,
  }) {
    if (!present.contains(id)) return;
    final links = degree[id] ?? 0;
    nodes.add(
      GraphNode(
        id: id,
        kind: kind,
        label: label,
        links: links,
        highlight: active && (kind == GraphNodeKind.goal || links == maxDegree),
      ),
    );
  }

  // Цели — всегда в графе, даже без связей: это опорные узлы.
  for (final goal in goals) {
    final id = 'goal:${goal.id}';
    if (degree[id] == null) {
      present.add(id);
    }
    addNode(id, GraphNodeKind.goal, goal.title, active: !goalCompleted(goal));
  }
  for (final task in tasks) {
    if (task.deletedAt != null) continue;
    addNode(
      'task:${task.id}',
      GraphNodeKind.task,
      task.title,
      active: !task.done,
    );
  }
  for (final habit in habits) {
    addNode('habit:${habit.id}', GraphNodeKind.habit, habit.name);
  }
  for (final note in notes) {
    if (note.deletedAt != null) continue;
    addNode(
      'note:${note.id}',
      GraphNodeKind.note,
      note.title.trim().isEmpty ? '·' : note.title,
    );
  }
  for (final tag in tagHolders.keys) {
    addNode('tag:$tag', GraphNodeKind.tag, '#$tag');
  }

  return RelationsGraph(nodes: nodes, edges: edges);
}

/// Детерминированная радиальная раскладка: самый связный узел в центре,
/// цели — внутренним кольцом, привязанное к ним — секторами вокруг цели,
/// теги и «свободные» узлы — внешним кольцом. Кольца эллиптические и
/// масштабируются по ширине и высоте области [bounds] (по умолчанию весь
/// холст [size]), поэтому широкий компактный вид занимает всю ширину.
Map<String, Offset> graphLayout(
  RelationsGraph graph,
  Size size, {
  Rect? bounds,
}) {
  final area = bounds ?? (Offset.zero & size);
  final center = area.center;
  final halfWidth = math.max(0.0, area.width / 2);
  final halfHeight = math.max(0.0, area.height / 2);
  final positions = <String, Offset>{};
  if (graph.nodes.isEmpty) return positions;

  final byId = {for (final node in graph.nodes) node.id: node};
  final degree = <String, int>{};
  for (final edge in graph.edges) {
    degree[edge.from] = (degree[edge.from] ?? 0) + 1;
    degree[edge.to] = (degree[edge.to] ?? 0) + 1;
  }

  // Хаб в центре — узел с максимальной степенью (цели в приоритете).
  final hub =
      ([...graph.nodes]..sort((a, b) {
            final aGoal = a.kind == GraphNodeKind.goal ? 1 : 0;
            final bGoal = b.kind == GraphNodeKind.goal ? 1 : 0;
            final byGoal = bGoal.compareTo(aGoal);
            if (byGoal != 0) return byGoal;
            return (degree[b.id] ?? 0).compareTo(degree[a.id] ?? 0);
          }))
          .first;
  positions[hub.id] = center;

  // Угол цели-якоря для каждого узла: привязки тянут к своей цели.
  String? anchorOf(String id, List<GraphEdge> edges) {
    for (final edge in edges) {
      if (edge.to == id && edge.kind == GraphEdgeKind.binding) {
        final anchor = byId[edge.from];
        if (anchor != null && anchor.kind == GraphNodeKind.goal) {
          return edge.from;
        }
      }
      if (edge.from == id && edge.kind == GraphEdgeKind.binding) {
        final anchor = byId[edge.to];
        if (anchor != null && anchor.kind == GraphNodeKind.goal) {
          return edge.to;
        }
      }
    }
    return null;
  }

  final goals =
      graph.nodes
          .where((node) => node.kind == GraphNodeKind.goal && node.id != hub.id)
          .toList()
        ..sort((a, b) => (degree[b.id] ?? 0).compareTo(degree[a.id] ?? 0));

  final goalAngles = <String, double>{};
  final goalCount = goals.length;
  for (var i = 0; i < goalCount; i++) {
    final angle = (i / goalCount) * 2 * math.pi - math.pi / 2;
    goalAngles[goals[i].id] = angle;
    positions[goals[i].id] =
        center + _ellipsePoint(angle, halfWidth * 0.44, halfHeight * 0.44);
  }

  // Остальные узлы: к кольцу цели-якоря или на внешнее кольцо.
  final anchored = <String, List<String>>{};
  final outer = <String>[];
  for (final node in graph.nodes) {
    if (positions.containsKey(node.id)) continue;
    final anchor = anchorOf(node.id, graph.edges);
    if (anchor != null && goalAngles.containsKey(anchor)) {
      anchored.putIfAbsent(anchor, () => []).add(node.id);
    } else {
      outer.add(node.id);
    }
  }

  for (final entry in anchored.entries) {
    final base = goalAngles[entry.key]!;
    final spread = 0.9;
    final items = entry.value;
    for (var i = 0; i < items.length; i++) {
      final t = items.length == 1
          ? 0.0
          : -spread / 2 + spread * i / (items.length - 1);
      final angle = base + t;
      positions[items[i]] =
          center + _ellipsePoint(angle, halfWidth * 0.80, halfHeight * 0.80);
    }
  }

  for (var i = 0; i < outer.length; i++) {
    final angle = (i / outer.length) * 2 * math.pi - math.pi / 4;
    positions[outer[i]] =
        center + _ellipsePoint(angle, halfWidth * 0.92, halfHeight * 0.92);
  }

  return positions;
}

Offset _ellipsePoint(double angle, double rx, double ry) =>
    Offset(math.cos(angle) * rx, math.sin(angle) * ry);
