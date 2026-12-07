import 'package:flutter/material.dart';

/// Строка подзадачи в форме: контроллер текста плюс признак выполненности.
class SubtaskItem {
  SubtaskItem({this.id, String title = '', this.done = false})
    : controller = TextEditingController(text: title);

  final String? id;
  final TextEditingController controller;
  bool done;
}

/// Строка под-расписания привычки: день недели + время + что делать.
class SlotItem {
  SlotItem({this.id, required this.weekday, this.time, String topic = ''})
    : controller = TextEditingController(text: topic);

  final String? id;
  int weekday; // 1 = понедельник, 7 = воскресенье
  String? time;
  final TextEditingController controller;
}
