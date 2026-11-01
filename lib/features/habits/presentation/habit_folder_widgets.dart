import 'package:flutter/material.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/features/habits/domain/habit_folders.dart';

IconData habitFolderIcon(String folder) => switch (folder) {
  'health' => Icons.favorite_outline,
  'work' => Icons.work_outline,
  'study' => Icons.school_outlined,
  'home' => Icons.home_outlined,
  _ => Icons.person_outline,
};

String habitFolderName(BuildContext context, String folder) {
  final l10n = context.l10n;
  return switch (folder) {
    'health' => l10n.habitFolderHealth,
    'work' => l10n.habitFolderWork,
    'study' => l10n.habitFolderStudy,
    'home' => l10n.habitFolderHome,
    _ => l10n.habitFolderPersonal,
  };
}

class HabitFolderFilter extends StatelessWidget {
  const HabitFolderFilter({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(context.l10n.filterAll),
              selected: selected == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
          for (final folder in habitFolders)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(
                  habitFolderIcon(folder),
                  size: 17,
                  color: selected == folder
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                ),
                label: Text(habitFolderName(context, folder)),
                selected: selected == folder,
                onSelected: (_) => onChanged(folder),
              ),
            ),
        ],
      ),
    );
  }
}

class HabitFolderPicker extends StatelessWidget {
  const HabitFolderPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final folder in habitFolders)
          ChoiceChip(
            avatar: Icon(habitFolderIcon(folder), size: 17),
            label: Text(habitFolderName(context, folder)),
            selected: selected == folder,
            onSelected: (_) => onChanged(folder),
          ),
      ],
    );
  }
}
