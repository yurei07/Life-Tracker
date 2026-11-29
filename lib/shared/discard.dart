import 'package:flutter/material.dart';

import 'package:life_tracker/core/l10n.dart';

/// Диалог «выйти без сохранения?» — возвращает true, если пользователь
/// согласен потерять изменения.
Future<bool> confirmDiscard(BuildContext context) async {
  final l10n = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.unsavedTitle),
      content: Text(l10n.unsavedBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.unsavedLeave),
        ),
      ],
    ),
  );
  return result == true;
}
