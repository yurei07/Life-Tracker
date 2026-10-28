import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/shared/async_view.dart';

class GoalsPage extends ConsumerWidget {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsStreamProvider);
    final goals = goalsAsync.value ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Цели')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addGoal(context, ref),
        icon: const Icon(Icons.flag),
        label: const Text('Новая цель'),
      ),
      body: goalsAsync.isLoading && goals.isEmpty
          ? loadingOrError(goalsAsync.error)
          : goals.isEmpty
              ? const Center(child: Text('Пока нет целей. Добавь первую.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: goals.length,
                  itemBuilder: (context, index) {
                    final goal = goals[index];
                    final percent = goal.target <= 0
                        ? 0.0
                        : (goal.progress / goal.target).clamp(0.0, 1.0);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      Color(goal.color).withValues(alpha: 0.25),
                                  child: Icon(Icons.flag,
                                      color: Color(goal.color)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        goal.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      if (goal.description.isNotEmpty)
                                        Text(
                                          goal.description,
                                          style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'del') {
                                      ref
                                          .read(goalRepositoryProvider)
                                          .deleteGoal(goal.id);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                        value: 'del', child: Text('Удалить')),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: percent,
                                      minHeight: 10,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${(percent * 100).round()}%',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: () => ref
                                      .read(goalRepositoryProvider)
                                      .updateProgress(
                                          goal.id, goal.progress - 5),
                                  icon: const Icon(Icons.remove),
                                  label: const Text('-5'),
                                ),
                                TextButton.icon(
                                  onPressed: () => ref
                                      .read(goalRepositoryProvider)
                                      .updateProgress(
                                          goal.id, goal.progress + 5),
                                  icon: const Icon(Icons.add),
                                  label: const Text('+5'),
                                ),
                                const Spacer(),
                                if (goal.dueDay != null)
                                  Text(DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag())
                                      .format(parseDayKey(goal.dueDay!))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Future<void> _addGoal(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final desc = TextEditingController();
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Новая цель',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: title,
                decoration: const InputDecoration(
                  labelText: 'Название цели',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: desc,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Описание / мотивация',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (title.text.trim().isEmpty) return;
                    await ref.read(goalRepositoryProvider).addGoal(
                          title: title.text.trim(),
                          description: desc.text.trim(),
                        );
                    if (context.mounted) Navigator.of(context).pop(true);
                  },
                  child: const Text('Сохранить'),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (created == true) {}
  }
}
