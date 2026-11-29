import 'package:flutter/material.dart';

import 'package:life_tracker/core/l10n.dart';

/// Удаляет запись и показывает снекбар с кнопкой «Отменить».
/// [undo] откатывает удаление через restore-метод репозитория.
Future<void> deleteWithUndo(
  BuildContext context, {
  required String message,
  required Future<void> Function() delete,
  required Future<void> Function() undo,
}) async {
  final l10n = context.l10n;
  await delete();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(label: l10n.undo, onPressed: () => undo()),
        duration: const Duration(seconds: 5),
      ),
    );
}
