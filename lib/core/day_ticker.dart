import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/dates.dart';

/// «Сегодняшний» день. Пересчитывается в полночь: все экраны,
/// которые его смотрят, перестраиваются после смены суток.
final todayProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final nextMidnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(nextMidnight.difference(now), () => ref.invalidateSelf());
  ref.onDispose(timer.cancel);
  return dayOf(now);
});
