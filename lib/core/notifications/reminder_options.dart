import 'package:flutter/material.dart';
import 'package:life_tracker/core/l10n.dart';

const reminderOffsets = [0, 5, 10, 15, 30, 60, 1440];

String reminderOffsetLabel(BuildContext context, int minutes) {
  final l10n = context.l10n;
  return switch (minutes) {
    0 => l10n.remindAtTime,
    60 => l10n.remindHour,
    1440 => l10n.remindDay,
    _ => l10n.remindMinutes(minutes),
  };
}

String reminderChoiceLabel(BuildContext context, int value) {
  final l10n = context.l10n;
  return switch (value) {
    -2 => l10n.remindDefaultLabel,
    -1 => l10n.remindOff,
    _ => reminderOffsetLabel(context, value),
  };
}

String weekdayShortLabel(BuildContext context, int day) {
  final l10n = context.l10n;
  return switch (day) {
    1 => l10n.weekdayMon,
    2 => l10n.weekdayTue,
    3 => l10n.weekdayWed,
    4 => l10n.weekdayThu,
    5 => l10n.weekdayFri,
    6 => l10n.weekdaySat,
    _ => l10n.weekdaySun,
  };
}
