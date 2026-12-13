import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_tracker/core/l10n.dart';

/// Одна команда быстрого ввода: подписка, иконка и действие.
class PaletteCommand {
  const PaletteCommand({
    required this.label,
    required this.icon,
    required this.run,
    this.keywords = '',
  });

  final String label;
  final IconData icon;
  final VoidCallback run;

  /// Дополнительные слова для поиска (в нижнем регистре).
  final String keywords;
}

/// Палитра команд (Ctrl+K / Cmd+K): поиск по подписке, Enter — первая
/// подходящая. Открывается из любого места приложения.
Future<void> showCommandPalette(
  BuildContext context, {
  required List<PaletteCommand> commands,
}) async {
  final theme = Theme.of(context);
  final search = TextEditingController();
  var query = '';

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setState) {
          final l10n = dialogContext.l10n;
          final lower = query.toLowerCase().trim();
          final visible = commands
              .where(
                (command) =>
                    lower.isEmpty ||
                    command.label.toLowerCase().contains(lower) ||
                    command.keywords.contains(lower),
              )
              .toList();
          return AlertDialog(
            title: Text(l10n.paletteTitle),
            contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            content: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: search,
                    autofocus: true,
                    textInputAction: TextInputAction.go,
                    onChanged: (value) => setState(() => query = value),
                    onSubmitted: (value) {
                      if (visible.isEmpty) return;
                      HapticFeedback.selectionClick();
                      Navigator.of(dialogContext).pop();
                      visible.first.run();
                    },
                    decoration: InputDecoration(
                      hintText: l10n.paletteSearchHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: visible.isEmpty && query.isNotEmpty
                          ? const Icon(Icons.search_off)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        l10n.paletteEmpty,
                        style: theme.textTheme.bodyMedium,
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: visible.length > 8 ? 8 : visible.length,
                        itemBuilder: (context, index) {
                          final command = visible[index];
                          return ListTile(
                            dense: true,
                            leading: Icon(command.icon),
                            title: Text(command.label),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(dialogContext).pop();
                              command.run();
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  search.dispose();
}
