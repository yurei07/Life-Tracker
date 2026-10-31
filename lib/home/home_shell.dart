import 'package:flutter/material.dart';
import 'package:life_tracker/core/notifications/reminder_scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/features/calendar/presentation/calendar_page.dart';
import 'package:life_tracker/features/goals/presentation/goals_page.dart';
import 'package:life_tracker/features/habits/presentation/habits_page.dart';
import 'package:life_tracker/features/notes/presentation/notes_page.dart';
import 'package:life_tracker/features/settings/settings_page.dart';
import 'package:life_tracker/features/sync/sync_controller.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/presentation/tasks_page.dart';
import 'package:life_tracker/features/today/today_page.dart';

const _panelRadius = 20.0;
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
    if (ref.read(syncSettingsProvider).autoOnStart) {
      ref.read(syncControllerProvider.notifier).syncNow();
    }
  }

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSchedulerProvider);
    final pages = <Widget>[
      TodayPage(onOpenTab: _select),
      const HabitsPage(),
      const TasksPage(),
      const CalendarPage(),
      const GoalsPage(),
      const NotesPage(),
      const SettingsPage(),
    ];
    final labels = const ['', '', '', '', '', '', ''];
    const icons = [
      Icons.home_outlined,
      Icons.repeat,
      Icons.checklist,
      Icons.calendar_month_outlined,
      Icons.flag_outlined,
      Icons.sticky_note_2_outlined,
      Icons.settings_outlined,
    ];
    const selectedIcons = [
      Icons.home,
      Icons.repeat,
      Icons.checklist,
      Icons.calendar_month,
      Icons.flag,
      Icons.sticky_note_2,
      Icons.settings,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final body = IndexedStack(index: _index, children: pages);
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
              child: NavigationBar(
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                selectedIndex: _index,
                onDestinationSelected: _select,
                destinations: [
                  for (var i = 0; i < icons.length; i++)
                    NavigationDestination(
                      icon: Icon(icons[i]),
                      selectedIcon: Icon(selectedIcons[i]),
                      label: '',
                    ),
                ],
              ),
            ),
          ),
        );
      },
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
    return Semantics(
      selected: selected,
      button: true,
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
        color: scheme.surfaceContainer,
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}
