import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';
import 'package:life_tracker/features/today/domain/day_progress.dart';
import 'package:life_tracker/widget/status_dump.dart';

DayProgress _progress(int done, int total) {
  return DayProgress(
    tasksDone: done,
    tasksTotal: total,
    habitsDone: 1,
    habitsTotal: 2,
    includeHabits: true,
  );
}



GamificationState _gam({
  int xp = 120,
  int level = 2,
  int xpInto = 20,
  int xpFor = 200,
  int shields = 1,
  int rhythm = 7,
  bool recovery = false,
  bool rest = false,
}) {
  return GamificationState(
    xp: xp,
    level: level,
    xpIntoLevel: xpInto,
    xpForNextLevel: xpFor,
    shields: shields,
    rhythm: rhythm,
    season: SeasonInfo(dayOfCycle: 10, week: 2, isRecovery: recovery),
    restToday: rest,
    returnBonus: false,
    events: const [],
    achievements: const [],
  );
}

void main() {
  test('статус-карта содержит день, прокачку и граф', () {
    final graph = RelationsGraph(
      nodes: const [
        GraphNode(id: 'a', kind: GraphNodeKind.goal, label: 'A', links: 1, highlight: true),
      ],
      edges: const [GraphEdge(from: 'a', to: 'b', kind: GraphEdgeKind.binding)],
    );
    final status = buildStatusMap(
      today: DateTime(2026, 12, 24),
      progress: _progress(3, 5),
      gam: _gam(),
      graph: graph,
    );

    expect(status['date'], '2026-12-24');
    expect((status['day'] as Map)['tasksDone'], 3);
    expect((status['day'] as Map)['percent'], 57);
    expect(status['level'], 2);
    expect(status['shields'], 1);
    expect(status['seasonWeek'], 2);
    expect((status['graph'] as Map)['nodes'], 1);
    expect((status['graph'] as Map)['edges'], 1);

    final json = jsonDecode(encodeStatusJson(status));
    expect(json['date'], '2026-12-24');
  });

  test('SVG-кольцо содержит процент, уровень и XP', () {
    final svg = buildStatusSvg(
      dayPercent: 60,
      level: 2,
      xp: 120,
      xpIntoLevel: 20,
      xpForLevel: 200,
    );
    expect(svg, contains('#0A0A0A'));
    expect(svg, contains('#D71920'));
    expect(svg, contains('60%'));
    expect(svg, contains('LVL 2'));
    expect(svg, contains('120 XP'));
    expect(svg, contains('svg'));
  });

  test('дефолтный путь — ~/.cache/life-tracker/status.json', () {
    final path = defaultStatusPath('json');
    expect(path.endsWith('life-tracker/status.json'), isTrue);
  });
}
