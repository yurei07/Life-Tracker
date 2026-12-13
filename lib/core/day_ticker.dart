import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';

/// «Сегодняшний» логический день. Учитывает сдвиг «конца дня»
/// (настройка dayEndShiftProvider) и пересчитывается на границе
/// логических суток: все экраны, которые его смотрят, перестраиваются.
final todayProvider = Provider<DateTime>((ref) {
  final shift = ref.watch(dayEndShiftProvider);
  final now = DateTime.now();
  final nextBoundary = nextLogicalDayBoundary(now, shiftMinutes: shift);
  final timer = Timer(nextBoundary.difference(now), () => ref.invalidateSelf());
  ref.onDispose(timer.cancel);
  return logicalDayOf(now, shiftMinutes: shift);
});
