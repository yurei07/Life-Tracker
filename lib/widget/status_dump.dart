import 'dart:convert';
import 'dart:io';

import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';
import 'package:life_tracker/features/today/domain/day_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Краткий статус дня для вывода в Waybar / Eww / Quickshell.
/// `--status-json [файл]` пишет JSON, `--status-svg [файл]` — SVG-кольцо.
Map<String, dynamic> buildStatusMap({
  required DateTime today,
  required DayProgress progress,
  required GamificationState gam,
  required RelationsGraph graph,
}) {
  return {
    'date': dayKey(today),
    'day': {
      'percent': progress.percent,
      'tasksDone': progress.tasksDone,
      'tasksTotal': progress.tasksTotal,
      'habitsDone': progress.habitsDone,
      'habitsTotal': progress.habitsTotal,
    },
    'level': gam.level,
    'xp': gam.xp,
    'xpIntoLevel': gam.xpIntoLevel,
    'xpForLevel': gam.xpForNextLevel,
    'shields': gam.shields,
    'rhythm': gam.rhythm,
    'seasonWeek': gam.season.week,
    'recoveryWeek': gam.season.isRecovery,
    'restToday': gam.restToday,
    'graph': {'nodes': graph.nodes.length, 'edges': graph.edges.length},
    'updatedAt': DateTime.now().toIso8601String(),
  };
}

String encodeStatusJson(Map<String, dynamic> status) =>
    const JsonEncoder.withIndent('  ').convert(status);

/// SVG-кольцо дня в стиле Nothing OS: чёрный фон, серое кольцо,
/// красная дуга прогресса, крупный процент и уровень.
String buildStatusSvg({
  required int dayPercent,
  required int level,
  required int xp,
  required int xpIntoLevel,
  required int xpForLevel,
}) {
  const size = 240.0;
  const center = 120.0;
  const radius = 78.0;
  const circumference = 2 * 3.141592653589793 * radius;
  final share = (dayPercent / 100).clamp(0.0, 1.0);
  final dash = (circumference * share).toStringAsFixed(1);
  final xpShare =
      xpForLevel == 0 ? 0.0 : (xpIntoLevel / xpForLevel).clamp(0.0, 1.0);
  final xpDash = (48.0 * xpShare).toStringAsFixed(1);

  return '''
<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 $size $size">
  <rect width="$size" height="$size" rx="28" fill="#0A0A0A"/>
  <circle cx="$center" cy="$center" r="$radius" fill="none" stroke="#2A2A2A"
          stroke-width="10"/>
  <circle cx="$center" cy="$center" r="$radius" fill="none" stroke="#D71920"
          stroke-width="10" stroke-linecap="round" stroke-dasharray="$dash 9999"
          transform="rotate(-90 $center $center)"/>
  <text x="$center" y="116" text-anchor="middle" fill="#FFFFFF"
        font-family="Inter, sans-serif" font-size="40" font-weight="800">$dayPercent%</text>
  <text x="$center" y="142" text-anchor="middle" fill="#9A9A9A"
        font-family="Inter, sans-serif" font-size="13" font-weight="600">LVL $level · $xp XP</text>
  <rect x="96" y="162" width="48" height="4" rx="2" fill="#2A2A2A"/>
  <rect x="96" y="162" width="$xpDash" height="4" rx="2" fill="#FFFFFF"/>
</svg>''';
}

/// Дефолтные пути для дамп-файлов: ~/.cache/life-tracker/status.json
/// (или $XDG_CACHE_HOME/life-tracker/status.json).
String defaultStatusPath(String kind) {
  final home = Platform.environment['HOME'] ?? '/tmp';
  final base = Platform.environment['XDG_CACHE_HOME'] ?? '$home/.cache';
  return '$base/life-tracker/status.$kind';
}

String? _flagValue(List<String> args, String flag) {
  final index = args.indexOf(flag);
  if (index < 0) return null;
  if (index + 1 < args.length && !args[index + 1].startsWith('--')) {
    return args[index + 1];
  }
  return defaultStatusPath(flag == '--status-json' ? 'json' : 'svg');
}

/// Собирает статус из базы и пишет запрошенные файлы.
Future<void> runStatusDump(List<String> args) async {
  final jsonPath = _flagValue(args, '--status-json');
  final svgPath = _flagValue(args, '--status-svg');
  if (jsonPath == null && svgPath == null) return;

  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.open();

  final habits = await (db.select(db.habits)
        ..where((row) => row.deletedAt.isNull()))
      .get();
  final logs = await (db.select(db.habitLogs)
        ..where((row) => row.deletedAt.isNull()))
      .get();
  final tasks = await db.select(db.tasks).get();
  final goals = await db.select(db.goals).get();
  final notes = await db.select(db.notes).get();

  final shift = prefs.getInt('settings.dayEndShift') ?? 0;
  final today = logicalDayOf(DateTime.now(), shiftMinutes: shift);
  final includeHabits = prefs.getBool('progress.includeHabits') ?? true;
  final aliveTasks = tasks.where((task) => task.deletedAt == null).toList();
  final progress = computeDayProgress(
    tasks: aliveTasks,
    habits: habits,
    logs: logs,
    today: today,
    includeHabits: includeHabits,
  );
  final gam = await XpService(db, prefs).load(
    today: today,
    habits: habits,
    logs: logs,
    tasks: aliveTasks,
  );
  final graph = buildRelationsGraph(
    goals: goals,
    tasks: tasks,
    habits: habits,
    notes: notes,
  );

  final status = buildStatusMap(
    today: today,
    progress: progress,
    gam: gam,
    graph: graph,
  );

  if (jsonPath != null) {
    final file = File(jsonPath);
    await file.parent.create(recursive: true);
    await file.writeAsString(encodeStatusJson(status));
  }
  if (svgPath != null) {
    final file = File(svgPath);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      buildStatusSvg(
        dayPercent: progress.percent,
        level: gam.level,
        xp: gam.xp,
        xpIntoLevel: gam.xpIntoLevel,
        xpForLevel: gam.xpForNextLevel,
      ),
    );
  }
  await db.close();
}
