import 'package:flutter/material.dart';

import 'package:life_tracker/core/l10n.dart';

/// Удаляет запись и показывает снекбар с кнопкой «Отменить».
/// [undo] откатывает удаление через restore-метод репозитория.
/// [commit] выполняется, только если отмена так и не была нажата —
/// сюда выносится необратимая часть (например, удаление фото с сервера).
Future<void> deleteWithUndo(
  BuildContext context, {
  required String message,
  required Future<void> Function() delete,
  required Future<void> Function() undo,
  Future<void> Function()? commit,
}) async {
  final l10n = context.l10n;
  await delete();
  if (!context.mounted) {
    await commit?.call();
    return;
  }
  var undone = false;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () {
            undone = true;
            undo();
          },
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  await Future<void>.delayed(const Duration(seconds: 5));
  if (!undone) await commit?.call();
}
