import 'package:life_tracker/features/history/presentation/history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/checkin/presentation/day_checkin_sheet.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/today/domain/day_progress.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_detail_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_form_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/features/settings/sync_settings_section.dart';
import 'package:life_tracker/features/sync/sync_controller.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/tasks/presentation/task_due.dart';
import 'package:life_tracker/features/tasks/presentation/task_editor_page.dart';
import 'package:life_tracker/features/goals/presentation/goals_page.dart';
import 'package:life_tracker/l10n/app_localizations.dart';
import 'package:life_tracker/shared/async_view.dart';

const _habitsTab = 1;
const _tasksTab = 2;
const _goalsTab = 5;
const _notesTab = 6;

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key, this.onOpenTab, this.onOpenPalette});

  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenPalette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsStreamProvider);
    final logsAsync = ref.watch(habitLogsStreamProvider);
    final tasksAsync = ref.watch(tasksStreamProvider);
    final notesAsync = ref.watch(notesStreamProvider);
    final goalsAsync = ref.watch(goalsStreamProvider);
    final slotsAsync = ref.watch(habitSlotsStreamProvider);
    ref.watch(todayProvider);

    final habits = habitsAsync.value ?? [];
    final logs = logsAsync.value ?? [];
    final tasks = tasksAsync.value ?? [];
    final notes = notesAsync.value ?? [];
    final goals = goalsAsync.value ?? [];

    return Scaffold(
      body:
          (habitsAsync.isLoading && habits.isEmpty) ||
              (logsAsync.isLoading && logs.isEmpty) ||
              (tasksAsync.isLoading && tasks.isEmpty)
          ? loadingOrError(
              habitsAsync.error ??
                  logsAsync.error ??
                  tasksAsync.error ??
                  notesAsync.error,
            )
          : _TodayBody(
              habits: habits,
              logs: logs,
              slots: slotsAsync.value ?? const <HabitSlot>[],
              tasks: tasks,
              notes: notes,
              goals: goals,
              onOpenTab: onOpenTab,
              onOpenPalette: onOpenPalette,
            ),
    );
  }
}

class _TodayBody extends ConsumerStatefulWidget {
  const _TodayBody({
    required this.habits,
    required this.logs,
    required this.slots,
    required this.tasks,
    required this.notes,
    required this.goals,
    required this.onOpenTab,
    this.onOpenPalette,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<HabitSlot> slots;
  final List<Task> tasks;
  final List<Note> notes;
  final List<Goal> goals;
  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenPalette;

  @override
  ConsumerState<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends ConsumerState<_TodayBody>
    with SingleTickerProviderStateMixin {
  final _search = TextEditingController();
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _search.dispose();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = ref.watch(todayProvider);
    final now = today;
    final day = dayKey(today);
    final includeHabits = ref.watch(includeHabitsInDayProgressProvider);
    final focusLimit = ref.watch(focusLimitProvider);

    // Прогресс дня: задачи и (по настройке) привычки наравне.
    // Пустой день не ломается: percent = 0.
    final progress = computeDayProgress(
      tasks: widget.tasks,
      habits: widget.habits,
      logs: widget.logs,
      today: today,
      includeHabits: includeHabits,
    );
    final percent = progress.percent;

    final dueHabits = widget.habits
        .where((habit) => isDueOn(habit, today))
        .toList();
    final todayTasks = widget.tasks
        .where(
          (task) =>
              task.deletedAt == null &&
              (task.dueDay == null || task.dueDay == day),
        )
        .toList();
    final pendingTasks = todayTasks.where((task) => !task.done).toList();
    final recentNotes = widget.notes.take(4).toList();

    // Кэшируем статистику привычек на один билд (используется плитками).
    final habitStats = <String, HabitStats>{
      for (final habit in widget.habits)
        habit.id: computeStats(habit, widget.logs, today),
    };

    final query = _search.text.toLowerCase().trim();
    final taskLimit = focusLimit <= 0 ? pendingTasks.length : focusLimit;
    final searchedTasks = query.isEmpty
        ? pendingTasks.take(taskLimit)
        : widget.tasks
              .where(
                (t) =>
                    t.deletedAt == null &&
                    (t.title.toLowerCase().contains(query) ||
                        t.notes.toLowerCase().contains(query) ||
                        t.tags.toLowerCase().contains(query)),
              )
              .take(taskLimit);
    final searchedNotes = query.isEmpty
        ? const <Note>[]
        : widget.notes
              .where(
                (note) =>
                    note.title.toLowerCase().contains(query) ||
                    note.body.toLowerCase().contains(query) ||
                    note.tags.toLowerCase().contains(query),
              )
              .take(6);
    final searchedHabits = query.isEmpty
        ? const <Habit>[]
        : widget.habits
              .where(
                (habit) =>
                    habit.name.toLowerCase().contains(query) ||
                    habit.description.toLowerCase().contains(query),
              )
              .take(6);
    final searchedGoals = query.isEmpty
        ? const <Goal>[]
        : widget.goals
              .where(
                (goal) =>
                    goal.title.toLowerCase().contains(query) ||
                    goal.description.toLowerCase().contains(query) ||
                    goal.category.toLowerCase().contains(query),
              )
              .take(6);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          FadeTransition(
            opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.02),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut)),
              child: _GreetingCard(
                greeting: _greeting(context),
                subtitle: progress.allDone
                    ? l10n.homeAllDone
                    : context.l10n.homeFocusHint,
                date: _dateText(locale, now),
                percent: percent,
                tasksDone: progress.tasksDone,
                tasksTotal: progress.tasksTotal,
                habitsDone: progress.habitsDone,
                habitsTotal: progress.habitsTotal,
                showHabits: includeHabits,
              ),
            ),
          ),
          _SyncStaleBanner(),
          const SizedBox(height: 12),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: scheme.surfaceContainerHigh,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.l10n.homeSearchHint,
                prefixIcon: Icon(Icons.search, color: scheme.primary),
                suffixIcon: widget.onOpenPalette == null
                    ? null
                    : IconButton(
                        tooltip: context.l10n.paletteTitle,
                        onPressed: widget.onOpenPalette,
                        icon: const Icon(Icons.bolt_rounded),
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HistoryPage()),
                  ),
                  icon: const Icon(Icons.history),
                  label: Text(context.l10n.historyTitle),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => showDayCheckInSheet(context, ref),
                  icon: const Icon(Icons.sentiment_satisfied_outlined),
                  label: Text(context.l10n.checkinSheetTitle),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SectionHeader(
            title: context.l10n.homeMyGoals,
            icon: Icons.flag,
            onOpen: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(_goalsTab),
          ),
          const SizedBox(height: 8),
          if (widget.goals.isEmpty)
            _EmptyCard(
              text: context.l10n.goalsEmpty,
              icon: Icons.flag_outlined,
              action: context.l10n.goalNewTitle,
              onAction: widget.onOpenTab == null
                  ? null
                  : () => widget.onOpenTab!(_goalsTab),
            )
          else ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.goals.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final goal = widget.goals[index];
                  final percent = goal.target <= 0
                      ? 0.0
                      : (goal.progress / goal.target).clamp(0.0, 1.0);
                  return Container(
                    width: 240,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: scheme.surfaceContainerLow,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              child: Icon(
                                Icons.flag,
                                color: scheme.primary,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                goal.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          '${(percent * 100).round()}%',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: percent,
                            minHeight: 4,
                            backgroundColor: scheme.surfaceContainerHighest,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          goal.description.isEmpty
                              ? context.l10n.homeGoalDefault
                              : goal.description,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 20),
          _SectionHeader(
            title: l10n.homeHabits,
            icon: Icons.repeat,
            onOpen: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(_habitsTab),
          ),
          const SizedBox(height: 8),
          if (dueHabits.isEmpty)
            _EmptyCard(
              text: l10n.homeHabitsEmpty,
              icon: Icons.repeat,
              action: l10n.todayAddHabit,
              onAction: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const HabitFormPage())),
            )
          else
            for (final habit in dueHabits)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _HomeHabitTile(
                  habit: habit,
                  log: logFor(widget.logs, habit.id, day),
                  day: day,
                  slots: widget.slots,
                  stats: habitStats[habit.id]!,
                ),
              ),
          const SizedBox(height: 20),
          _SectionHeader(
            title: l10n.homeTasks,
            icon: Icons.checklist,
            onOpen: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(_tasksTab),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (searchedTasks.isEmpty &&
                    searchedNotes.isEmpty &&
                    searchedHabits.isEmpty &&
                    searchedGoals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline, color: scheme.primary),
                        const SizedBox(width: 10),
                        Expanded(child: Text(l10n.homeTasksEmpty)),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TaskEditorPage(),
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(l10n.tasksAdd),
                        ),
                      ],
                    ),
                  )
                else ...[
                  for (final task in searchedTasks) _HomeTaskTile(task: task),
                  for (final note in searchedNotes)
                    _HomeSearchNoteTile(note: note),
                  for (final habit in searchedHabits)
                    _HomeSearchHabitTile(
                      habit: habit,
                      stats: habitStats[habit.id]!,
                    ),
                  for (final goal in searchedGoals)
                    _HomeSearchGoalTile(goal: goal),
                ],
                if (query.isNotEmpty) _CreateTaskFromSearch(query: query),
                const Divider(height: 1),
                const _QuickAddTask(),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionHeader(
            title: l10n.homeNotes,
            icon: Icons.sticky_note_2_outlined,
            onOpen: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(_notesTab),
          ),
          const SizedBox(height: 8),
          if (recentNotes.isEmpty)
            _EmptyCard(
              text: l10n.homeNotesEmpty,
              icon: Icons.sticky_note_2_outlined,
              action: l10n.noteNewTitle,
              onAction: () => _openNote(context),
            )
          else
            SizedBox(
              height: 158,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recentNotes.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  if (index == recentNotes.length) {
                    return _AddNoteCard(onTap: () => _openNote(context));
                  }
                  return _NotePreviewCard(note: recentNotes[index]);
                },
              ),
            ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.insights, color: scheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.l10n.homeActivityTitle,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _HeatmapGrid(
                      habits: widget.habits,
                      logs: widget.logs,
                      tasks: widget.tasks,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        for (final entry in [
                          (0, context.l10n.activityLevel0),
                          (1, context.l10n.activityLevel1),
                          (2, context.l10n.activityLevel2),
                          (3, context.l10n.activityLevel3),
                          (4, context.l10n.activityLevel4),
                        ])
                          _LegendDot(
                            color: _heatmapColor(scheme, entry.$1),
                            label: entry.$2,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openNote(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const NoteEditorPage()));
  }

  String _greeting(BuildContext context) {
    final l10n = context.l10n;
    final hour = DateTime.now().hour;
    if (hour < 5) return l10n.greetingNight;
    if (hour < 12) return l10n.greetingMorning;
    if (hour < 18) return l10n.greetingDay;
    return l10n.greetingEvening;
  }

  String _dateText(String locale, DateTime now) {
    final text = DateFormat('EEEE, d MMMM', locale).format(now);
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

// Остальные классы оставляю как были (сокращённо, но нужны)
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const spacing = 16.0;
    for (var x = 8.0; x < size.width; x += spacing) {
      for (var y = 8.0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _SyncStaleBanner extends ConsumerWidget {
  const _SyncStaleBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(syncSettingsProvider);
    if (!settings.isConfigured) return const SizedBox.shrink();

    final sync = ref.watch(syncControllerProvider);
    if (sync.phase == SyncPhase.running || sync.phase == SyncPhase.ok) {
      return const SizedBox.shrink();
    }
    final hasError = sync.phase == SyncPhase.error;

    final lastOkMs =
        ref.watch(sharedPreferencesProvider).getInt(syncLastOkAtKey) ?? 0;
    final agoMs = DateTime.now().millisecondsSinceEpoch - lastOkMs;
    final dayMs = const Duration(hours: 24).inMilliseconds;
    if (!hasError && lastOkMs != 0 && agoMs < dayMs) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final when = lastOkMs == 0
        ? l10n.syncNeverSynced
        : _syncAgoText(l10n, agoMs);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: hasError
              ? scheme.errorContainer.withValues(alpha: 0.5)
              : scheme.surfaceContainerHigh,
          border: Border.all(
            color: hasError ? scheme.error.withValues(alpha: 0.4) : scheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Icon(
              hasError ? Icons.sync_problem_outlined : Icons.cloud_off_outlined,
              size: 20,
              color: hasError ? scheme.error : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasError ? syncErrorText(l10n, sync.error!) : l10n.syncStaleTitle,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  if (!hasError)
                    Text(
                      l10n.syncStaleSubtitle(when),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(syncControllerProvider.notifier).syncNow(),
              child: Text(l10n.syncRetry),
            ),
          ],
        ),
      ),
    );
  }
}

String _syncAgoText(AppLocalizations l10n, int agoMs) {
  final hours = agoMs ~/ const Duration(hours: 1).inMilliseconds;
  if (hours < 1) return l10n.syncJustNow;
  if (hours < 48) return l10n.syncAgoHours(hours);
  return l10n.syncAgoDays(hours ~/ 24);
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({
    required this.greeting,
    required this.subtitle,
    required this.date,
    required this.percent,
    required this.tasksDone,
    required this.tasksTotal,
    required this.habitsDone,
    required this.habitsTotal,
    required this.showHabits,
  });

  final String greeting;
  final String subtitle;
  final String date;
  final int percent;
  final int tasksDone;
  final int tasksTotal;
  final int habitsDone;
  final int habitsTotal;
  final bool showHabits;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DotGridPainter(
                  color: scheme.onSurface.withValues(alpha: 0.16),
                ),
              ),
            ),
          ),
          Positioned(
            right: 22,
            top: 14,
            child: Text(
              'NOTHING',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
                letterSpacing: 3,
                fontSize: 8,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              date.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        greeting,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.4,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _SummaryPill(
                            icon: Icons.checklist,
                            text: l10n.homeTasksSummary(tasksDone, tasksTotal),
                          ),
                          if (showHabits)
                            _SummaryPill(
                              icon: Icons.repeat,
                              text: l10n.homeHabitsSummary(
                                habitsDone,
                                habitsTotal,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (percent / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: scheme.surfaceContainerHighest,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _ProgressRing(percent: percent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.onSurface),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = (percent / 100).clamp(0.0, 1.0);

    return SizedBox(
      width: 92,
      height: 92,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: animated,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: scheme.primary,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (percent >= 100)
                    Icon(Icons.check, size: 16, color: scheme.primary),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.onOpen,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (onOpen != null)
          TextButton(onPressed: onOpen, child: Text(context.l10n.homeViewAll)),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.text,
    required this.icon,
    required this.action,
    this.onAction,
  });

  final String text;
  final IconData icon;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

class _HomeHabitTile extends ConsumerWidget {
  const _HomeHabitTile({
    required this.habit,
    required this.log,
    required this.day,
    required this.slots,
    required this.stats,
  });

  final Habit habit;
  final HabitLog? log;
  final String day;
  final List<HabitSlot> slots;
  final HabitStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final repo = ref.read(habitRepositoryProvider);
    final compact = ref.watch(compactCardsProvider);
    // Недельная привычка: галочка отражает закрытую недельную норму,
    // а не отметку конкретного дня.
    final completed = habit.scheduleKind == ScheduleKind.weekly
        ? stats.weekDone >= habit.timesPerWeek
        : isCompleted(habit, log);
    final currentLog = log;
    final value = (currentLog != null && currentLog.status == LogStatus.done)
        ? currentLog.value
        : 0.0;

    final String subtitle;
    if (isFrozen(log)) {
      subtitle = l10n.legendFrozen;
    } else if (habit.scheduleKind == ScheduleKind.weekly) {
      subtitle = l10n.weekProgress(stats.weekDone, habit.timesPerWeek);
    } else if (habit.kind == HabitKind.count) {
      subtitle =
          '${l10n.habitTargetLabel}: ${formatAmount(habit.target)} ${habit.unit}'
              .trim();
    } else {
      subtitle = streakText(context, habit, stats.currentStreak);
    }

    // Под-расписание: что запланировано на сегодня у этой привычки.
    final weekday = dayOf(parseDayKey(day)).weekday;
    final slot = slots
        .where((entry) => entry.habitId == habit.id && entry.weekday == weekday)
        .firstOrNull;
    final slotLabel = slot == null
        ? ''
        : [
            slot.time ?? '',
            slot.topic.trim(),
          ].where((part) => part.isNotEmpty).join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => HabitDetailPage(habitId: habit.id)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, compact ? 6 : 10, 8, compact ? 6 : 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Color(habit.color).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  completed ? Icons.check : Icons.circle_outlined,
                  size: 20,
                  color: Color(habit.color),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: completed
                            ? TextDecoration.lineThrough
                            : null,
                        color: completed ? scheme.onSurfaceVariant : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      slotLabel.isEmpty ? subtitle : '$subtitle · $slotLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              habit.kind == HabitKind.check
                  ? Checkbox(
                      value: completed,
                      shape: const CircleBorder(),
                      onChanged: (checked) {
                        HapticFeedback.selectionClick();
                        repo.setValue(habit.id, day, checked == true ? 1 : 0);
                      },
                    )
                  : CountControl(
                      value: value,
                      onChanged: (next) {
                        HapticFeedback.selectionClick();
                        repo.setValue(habit.id, day, next);
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTaskTile extends ConsumerWidget {
  const _HomeTaskTile({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final repo = ref.read(taskRepositoryProvider);
    final due = taskDueLabel(
      context,
      task,
      today: ref.watch(todayProvider),
    );
    final priority = task.priority;

    Color dot = scheme.primary;
    if (priority == 'high') dot = scheme.error;
    if (priority == 'low') dot = scheme.tertiary;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        repo.setDone(task.id, !task.done);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 12, 4),
        child: Row(
          children: [
            Checkbox(
              value: task.done,
              shape: const CircleBorder(),
              onChanged: (value) {
                HapticFeedback.selectionClick();
                repo.setDone(task.id, value == true);
              },
            ),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration: task.done ? TextDecoration.lineThrough : null,
                      color: task.done ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  if (due != null)
                    Text(
                      due.text,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: due.overdue ? scheme.error : scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSearchNoteTile extends StatelessWidget {
  const _HomeSearchNoteTile({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.sticky_note_2_outlined),
      title: Text(
        note.title.isEmpty ? context.l10n.noteWithoutTitle : note.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(note.body, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note))),
    );
  }
}

class _HomeSearchHabitTile extends StatelessWidget {
  const _HomeSearchHabitTile({required this.habit, required this.stats});

  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    final subtitle = habit.scheduleKind == ScheduleKind.weekly
        ? context.l10n.weekProgress(stats.weekDone, habit.timesPerWeek)
        : context.l10n.streakDays(stats.currentStreak);
    return ListTile(
      leading: Icon(
        habit.kind == HabitKind.check
            ? Icons.check_circle_outline
            : Icons.numbers,
        color: Color(habit.color),
      ),
      title: Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HabitDetailPage(habitId: habit.id)),
      ),
    );
  }
}

class _HomeSearchGoalTile extends StatelessWidget {
  const _HomeSearchGoalTile({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final percent = goal.target <= 0
        ? 0
        : ((goal.progress / goal.target) * 100).round().clamp(0, 100);
    return ListTile(
      leading: const Icon(Icons.flag_outlined),
      title: Text(goal.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        goal.description.isEmpty ? '$percent%' : '$percent% · ${goal.description}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalsPage(initialQuery: goal.title)),
      ),
    );
  }
}

class _CreateTaskFromSearch extends ConsumerWidget {
  const _CreateTaskFromSearch({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.add_task),
      title: Text(
        context.l10n.homeCreateTask(query),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () => ref
          .read(taskRepositoryProvider)
          .addTask(query, dueDay: dayKey(ref.read(todayProvider))),
    );
  }
}

class _QuickAddTask extends ConsumerStatefulWidget {
  const _QuickAddTask();

  @override
  ConsumerState<_QuickAddTask> createState() => _QuickAddTaskState();
}

class _QuickAddTaskState extends ConsumerState<_QuickAddTask> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    await ref
        .read(taskRepositoryProvider)
        .addTask(title, dueDay: dayKey(ref.read(todayProvider)));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _add(),
      decoration: InputDecoration(
        hintText: context.l10n.homeQuickAdd,
        prefixIcon: const Icon(Icons.add),
        suffixIcon: IconButton(
          tooltip: context.l10n.save,
          onPressed: _add,
          icon: const Icon(Icons.arrow_upward),
        ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

class _NotePreviewCard extends StatelessWidget {
  const _NotePreviewCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final title = note.title.trim().isEmpty
        ? l10n.noteWithoutTitle
        : note.title;

    return SizedBox(
      width: 190,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.photoId != null)
                NotePhoto(
                  photoId: note.photoId!,
                  width: double.infinity,
                  height: 82,
                  radius: 0,
                )
              else
                Container(
                  height: 4,
                  color: scheme.primary.withValues(alpha: 0.6),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (note.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        note.body.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddNoteCard extends StatelessWidget {
  const _AddNoteCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 130,
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerHigh,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline, color: scheme.primary, size: 30),
              const SizedBox(height: 8),
              Text(
                context.l10n.noteNewTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _heatmapColor(ColorScheme scheme, int count) {
  if (count <= 0) return scheme.surfaceContainerHighest;
  final opacity = switch (count) {
    1 => 0.25,
    2 => 0.45,
    3 => 0.65,
    _ => 0.9,
  };
  return Color.alphaBlend(
    scheme.primary.withValues(alpha: opacity),
    scheme.surface,
  );
}

class _HeatmapGrid extends ConsumerWidget {
  const _HeatmapGrid({
    required this.habits,
    required this.logs,
    required this.tasks,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final today = ref.watch(todayProvider);
    final firstDay = addDays(startOfWeek(today), -11 * 7);
    final logsByPair = {
      for (final log in logs) '${log.habitId}:${log.day}': log,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var weekday = 0; weekday < 7; weekday++)
          Padding(
            padding: EdgeInsets.only(bottom: weekday == 6 ? 0 : 4),
            child: Row(
              children: [
                for (var week = 0; week < 12; week++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: week == 11 ? 0 : 4),
                      child: _HeatmapCell(
                        date: addDays(firstDay, week * 7 + weekday),
                        today: today,
                        habits: habits,
                        logs: logs,
                        logsByPair: logsByPair,
                        tasks: tasks,
                        emptyColor: scheme.surface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HeatmapCell extends StatelessWidget {
  const _HeatmapCell({
    required this.date,
    required this.today,
    required this.habits,
    required this.logs,
    required this.logsByPair,
    required this.tasks,
    required this.emptyColor,
  });

  final DateTime date;
  final DateTime today;
  final List<Habit> habits;
  final List<HabitLog> logs;
  final Map<String, HabitLog> logsByPair;
  final List<Task> tasks;
  final Color emptyColor;

  @override
  Widget build(BuildContext context) {
    if (date.isAfter(today)) {
      return AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: emptyColor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      );
    }

    final key = dayKey(date);
    var due = 0;
    var done = 0;
    var progress = 0.0;
    for (final habit in habits) {
      if (date.isBefore(parseDayKey(habit.createdDay))) continue;
      final log = logsByPair['${habit.id}:$key'];
      // Недельная привычка не «должна» в каждый день: день красится
      // только когда в этот день было выполнение.
      if (habit.scheduleKind == ScheduleKind.weekly) {
        if (isCompleted(habit, log)) done++;
        continue;
      }
      if (!isDueOn(habit, date)) continue;
      due++;
      if (isCompleted(habit, log)) {
        done++;
        progress += 1;
      } else if (isFrozen(log)) {
        progress += 1;
      } else if (log != null &&
          log.status == LogStatus.done &&
          habit.target > 0) {
        progress += (log.value / habit.target).clamp(0.0, 1.0);
      }
    }
    final habitLevel = progress == 0 || due == 0
        ? 0
        : ((progress / due) * 4).ceil().clamp(1, 4);
    final doneTasks = tasks
        .where((task) => taskCompletionDay(task) == date)
        .length;
    final taskLevel = doneTasks.clamp(0, 4);
    final level = habitLevel > taskLevel ? habitLevel : taskLevel;

    return Tooltip(
      message:
          '$key • $done/$due • '
          '${context.l10n.historyTasksLine(doneTasks)}',
      child: Material(
        color: _heatmapColor(Theme.of(context).colorScheme, level),
        borderRadius: BorderRadius.circular(3),
        child: InkWell(
          borderRadius: BorderRadius.circular(3),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (_) => _ActivityDaySheet(
              date: date,
              habits: habits,
              logs: logs,
              tasks: tasks,
            ),
          ),
          child: const AspectRatio(aspectRatio: 1),
        ),
      ),
    );
  }
}

class _ActivityDaySheet extends StatelessWidget {
  const _ActivityDaySheet({
    required this.date,
    required this.habits,
    required this.logs,
    required this.tasks,
  });

  final DateTime date;
  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final key = dayKey(date);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dayHabits = habits
        .where((habit) => !date.isBefore(parseDayKey(habit.createdDay)))
        .toList();
    final completed = dayHabits.where(
      (habit) => isCompleted(habit, logFor(logs, habit.id, key)),
    );
    final doneTasks = tasks
        .where((task) => taskCompletionDay(task) == dayOf(date))
        .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat.yMMMMd(locale).format(date),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.homeHabitsCompleted(completed.length),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (dayHabits.isEmpty)
              Text(context.l10n.homeNoHabitsThatDay)
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final habit in dayHabits)
                      _ActivityHabitTile(
                        habit: habit,
                        log: logFor(logs, habit.id, key),
                        due: isDueOn(habit, date),
                      ),
                  ],
                ),
              ),
            if (doneTasks.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                context.l10n.historyDoneTasksTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              for (final task in doneTasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivityHabitTile extends StatelessWidget {
  const _ActivityHabitTile({
    required this.habit,
    required this.log,
    required this.due,
  });

  final Habit habit;
  final HabitLog? log;
  final bool due;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final completed = isCompleted(habit, log);
    final frozen = isFrozen(log);
    final String status;
    if (!due) {
      status = context.l10n.habitStatusNotScheduled;
    } else if (frozen) {
      status = context.l10n.legendFrozen;
    } else if (completed) {
      status = habit.kind == HabitKind.count
          ? '${formatAmount(log?.value ?? 0)} ${habit.unit}'.trim()
          : context.l10n.legendDone;
    } else if (log != null && log?.status == LogStatus.done) {
      status =
          '${formatAmount(log?.value ?? 0)} / '
                  '${formatAmount(habit.target)} ${habit.unit}'
              .trim();
    } else {
      status = context.l10n.habitStatusMissed;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: Color(habit.color).withValues(alpha: 0.2),
        child: Icon(
          completed
              ? Icons.check
              : frozen
              ? Icons.ac_unit
              : Icons.circle_outlined,
          color: Color(habit.color),
        ),
      ),
      title: Text(habit.name),
      subtitle: Text(status),
      trailing: completed
          ? Icon(Icons.check_circle, color: scheme.primary)
          : null,
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
