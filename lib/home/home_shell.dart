import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/core/notifications/home_widget_service.dart';
import 'package:life_tracker/core/notifications/reminder_scheduler.dart';
import 'package:life_tracker/features/calendar/presentation/calendar_page.dart';
import 'package:life_tracker/features/goals/presentation/goals_page.dart';
import 'package:life_tracker/features/habits/presentation/habits_page.dart';
import 'package:life_tracker/features/history/presentation/history_page.dart';
import 'package:life_tracker/features/notes/presentation/notes_page.dart';
import 'package:life_tracker/features/settings/settings_page.dart';
import 'package:life_tracker/features/sync/sync_controller.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/presentation/tasks_page.dart';
import 'package:life_tracker/features/today/today_page.dart';

const _panelRadius = 24.0;
const _panelMargin = 12.0;

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _syncIfAuto);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncIfAuto());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _syncIfAuto() {
    // Если процесс был свёрнут через полночь, «сегодня» могло протухнуть:
    // сбрасываем, чтобы все экраны перестроились на актуальный день.
    ref.invalidate(todayProvider);
    ref.read(homeWidgetSyncProvider).applyWidgetToggles();
    if (ref.read(syncSettingsProvider).autoOnStart) {
      ref.read(syncControllerProvider.notifier).syncNow();
    }
  }

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSchedulerProvider);
    ref.watch(homeWidgetSyncProvider);
    final pages = <Widget>[
      TodayPage(onOpenTab: _select),
      const HabitsPage(),
      const TasksPage(),
      const CalendarPage(),
      const HistoryPage(),
      const GoalsPage(),
      const NotesPage(),
      const SettingsPage(),
    ];
    final l10n = context.l10n;
    final labels = [
      l10n.navToday,
      l10n.navHabits,
      l10n.navTasks,
      l10n.navCalendar,
      l10n.historyTitle,
      l10n.navGoals,
      l10n.navNotes,
      l10n.navSettings,
    ];
    const icons = [
      Icons.home_outlined,
      Icons.repeat,
      Icons.checklist,
      Icons.calendar_month_outlined,
      Icons.history,
      Icons.flag_outlined,
      Icons.sticky_note_2_outlined,
      Icons.settings_outlined,
    ];
    const selectedIcons = [
      Icons.home,
      Icons.repeat,
      Icons.checklist,
      Icons.calendar_month,
      Icons.history,
      Icons.flag,
      Icons.sticky_note_2,
      Icons.settings,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final body = _LazyIndexedStack(index: _index, children: pages);
        if (constraints.maxWidth >= 720) {
          return Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(_panelMargin),
              child: Row(
                children: [
                  _SideRail(
                    labels: labels,
                    icons: icons,
                    selectedIcons: selectedIcons,
                    selectedIndex: _index,
                    onSelected: _select,
                  ),
                  const SizedBox(width: _panelMargin),
                  Expanded(child: body),
                ],
              ),
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.fromLTRB(
              _panelMargin,
              0,
              _panelMargin,
              _panelMargin,
            ),
            child: _FloatingPanel(
              child: _BottomIconBar(
                labels: labels,
                icons: icons,
                selectedIcons: selectedIcons,
                selectedIndex: _index,
                onSelected: _select,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BottomIconBar extends StatelessWidget {
  const _BottomIconBar({
    required this.labels,
    required this.icons,
    required this.selectedIcons,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final List<IconData> icons;
  final List<IconData> selectedIcons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Row(
        children: [
          for (var i = 0; i < icons.length; i++)
            Expanded(
              child: Tooltip(
                message: labels[i],
                child: Semantics(
                  selected: i == selectedIndex,
                  button: true,
                  label: labels[i],
                  child: InkWell(
                    onTap: () => onSelected(i),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 46,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? scheme.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        i == selectedIndex ? selectedIcons[i] : icons[i],
                        size: 20,
                        color: i == selectedIndex
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.labels,
    required this.icons,
    required this.selectedIcons,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final List<IconData> icons;
  final List<IconData> selectedIcons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return _FloatingPanel(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < labels.length; i++)
              _RailItem(
                label: labels[i],
                icon: icons[i],
                selectedIcon: selectedIcons[i],
                selected: i == selectedIndex,
                onTap: () => onSelected(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 64,
            height: 52,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.secondaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingPanel extends StatelessWidget {
  const _FloatingPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(_panelRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

/// IndexedStack, который строит дочерние страницы лениво: страница собирается
/// при первом открытии вкладки и дальше сохраняет состояние.
class _LazyIndexedStack extends StatefulWidget {
  const _LazyIndexedStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<_LazyIndexedStack> {
  final _visited = <int>{};

  @override
  void initState() {
    super.initState();
    _visited.add(widget.index);
  }

  @override
  void didUpdateWidget(_LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _visited.contains(i) ? widget.children[i] : const SizedBox.shrink(),
      ],
    );
  }
}
