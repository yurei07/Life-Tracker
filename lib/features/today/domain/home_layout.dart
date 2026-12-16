import 'dart:convert';

/// Виджеты главного экрана. Порядок и видимость настраиваются
/// пользователем и хранятся локально.
enum HomeWidgetKind { dayProgress, tasks, goals, habits, notes, activity, stats, graph }

/// Стандартный порядок всех блоков.
const defaultHomeOrder = [
  HomeWidgetKind.dayProgress,
  HomeWidgetKind.tasks,
  HomeWidgetKind.goals,
  HomeWidgetKind.habits,
  HomeWidgetKind.notes,
  HomeWidgetKind.activity,
  HomeWidgetKind.stats,
  HomeWidgetKind.graph,
];

/// Блоки, скрытые по умолчанию.
const defaultHiddenHomeWidgets = [HomeWidgetKind.graph];

class HomeLayout {
  const HomeLayout({required this.order, required this.hidden});

  /// Порядок всех блоков (включая скрытые — их место сохраняется).
  final List<HomeWidgetKind> order;

  /// Скрытые блоки.
  final Set<HomeWidgetKind> hidden;

  static const HomeLayout standard = HomeLayout(
    order: defaultHomeOrder,
    hidden: {...defaultHiddenHomeWidgets},
  );

  factory HomeLayout.fromRaw(String? raw) {
    if (raw == null || raw.trim().isEmpty) return standard;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return standard;
      final orderNames = decoded['order'];
      final hiddenNames = decoded['hidden'];
      if (orderNames is! List) return standard;

      final parsed = <HomeWidgetKind>[];
      void addKind(Object? name) {
        if (name is! String) return;
        for (final kind in HomeWidgetKind.values) {
          if (kind.name == name && !parsed.contains(kind)) parsed.add(kind);
        }
      }

      for (final name in orderNames) {
        addKind(name);
      }
      final hidden = <HomeWidgetKind>{};
      if (hiddenNames is List) {
        for (final name in hiddenNames) {
          if (name is String) {
            for (final kind in HomeWidgetKind.values) {
              if (kind.name == name) hidden.add(kind);
            }
          }
        }
      }
      // Неизвестные имена отброшены, пропавшие блоки возвращаются в конец.
      for (final kind in defaultHomeOrder) {
        if (!parsed.contains(kind)) parsed.add(kind);
      }
      for (final kind in HomeWidgetKind.values) {
        if (!parsed.contains(kind)) parsed.add(kind);
      }
      if (parsed.isEmpty) return standard;
      return HomeLayout(order: parsed, hidden: hidden);
    } catch (_) {
      return standard;
    }
  }

  List<HomeWidgetKind> get visible => [
    for (final kind in order) if (!hidden.contains(kind)) kind,
  ];

  String toRaw() => jsonEncode({
    'order': [for (final kind in order) kind.name],
    'hidden': [for (final kind in hidden) kind.name],
  });

  /// Ставит видимый блок с индексом [oldIndex] на позицию [targetIndex]
  /// в списке видимых (координаты после удаления блока из списка).
  HomeLayout moveVisibleTo(int oldIndex, int targetIndex) {
    final visible = this.visible;
    if (oldIndex < 0 || oldIndex >= visible.length) return this;
    final moved = visible[oldIndex];
    final rest = [...visible]..removeAt(oldIndex);
    final adjusted = targetIndex.clamp(0, rest.length);
    final anchor = adjusted < rest.length ? rest[adjusted] : null;
    final order = [...this.order]..remove(moved);
    final insertAt = anchor == null ? order.length : order.indexOf(anchor);
    if (insertAt < 0) return this;
    final nextOrder = [...order]..insert(insertAt, moved);
    return HomeLayout(order: nextOrder, hidden: hidden);
  }

  /// Сдвигает блок на [delta] позиций среди видимых.
  HomeLayout moveVisible(HomeWidgetKind kind, int delta) {
    final index = visible.indexOf(kind);
    if (index < 0 || delta == 0) return this;
    final target = (index + delta).clamp(0, visible.length - 1);
    return moveVisibleTo(index, target);
  }

  /// Перестановка в координатах ReorderableListView.onReorder.
  HomeLayout reorderVisible(int oldIndex, int newIndex) {
    return moveVisibleTo(oldIndex, newIndex > oldIndex ? newIndex - 1 : newIndex);
  }

  HomeLayout setHidden(HomeWidgetKind kind, bool value) {
    final hidden = {...this.hidden};
    if (value) {
      hidden.add(kind);
    } else {
      hidden.remove(kind);
    }
    return HomeLayout(order: order, hidden: hidden);
  }
}
