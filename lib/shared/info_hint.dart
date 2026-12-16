import 'package:flutter/material.dart';
import 'package:life_tracker/core/l10n.dart';

class InfoHintButton extends StatelessWidget {
  const InfoHintButton({
    super.key,
    required this.title,
    required this.lines,
    this.iconSize = 18,
  });

  final String title;
  final List<String> lines;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IconButton(
      tooltip: title,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      icon: Icon(
        Icons.info_outline,
        size: iconSize,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, line) in lines.indexed) ...[
                  if (index > 0) const SizedBox(height: 10),
                  Text(line, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(dialogContext.l10n.close),
            ),
          ],
        ),
      ),
    );
  }
}
