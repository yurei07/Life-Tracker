import 'package:flutter/material.dart';

/// Строка подзадачи в форме: контроллер текста плюс признак выполненности.
class SubtaskItem {
  SubtaskItem({this.id, String title = '', this.done = false})
    : controller = TextEditingController(text: title);

  final String? id;
  final TextEditingController controller;
  bool done;
}
