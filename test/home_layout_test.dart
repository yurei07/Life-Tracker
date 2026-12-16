import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/features/today/domain/home_layout.dart';

void main() {
  test('стандартный макет: порядок, скрытые и видимые', () {
    final layout = HomeLayout.standard;
    expect(layout.order, defaultHomeOrder);
    expect(layout.hidden, {HomeWidgetKind.graph});
    expect(layout.visible.first, HomeWidgetKind.dayProgress);
    expect(layout.visible.contains(HomeWidgetKind.graph), isFalse);
    expect(layout.visible.last, HomeWidgetKind.stats);
  });

  test('JSON round-trip сохраняет порядок и скрытые', () {
    final layout = HomeLayout.standard
        .setHidden(HomeWidgetKind.notes, true)
        .moveVisible(HomeWidgetKind.tasks, -1);
    final restored = HomeLayout.fromRaw(layout.toRaw());
    expect(restored.order, layout.order);
    expect(restored.hidden, layout.hidden);
  });

  test('мусор и пустое значение дают стандартный макет', () {
    expect(HomeLayout.fromRaw(null).order, defaultHomeOrder);
    expect(HomeLayout.fromRaw('').order, defaultHomeOrder);
    expect(HomeLayout.fromRaw('not json').order, defaultHomeOrder);
    expect(HomeLayout.fromRaw('{"order": "oops"}').order, defaultHomeOrder);
  });

  test('неизвестные имена отбрасываются, пропавшие блоки возвращаются', () {
    final layout = HomeLayout.fromRaw(
      '{"order":["tasks","goals","future-widget"],"hidden":["notes","ghost"]}',
    );
    expect(layout.visible.first, HomeWidgetKind.tasks);
    expect(layout.hidden, {HomeWidgetKind.notes});
    expect(layout.order, hasLength(HomeWidgetKind.values.length));
    for (final kind in HomeWidgetKind.values) {
      expect(layout.order.contains(kind), isTrue);
    }
    // Пропавшие блоки дописаны в конец в стандартном порядке;
    // graph не скрыт этим payload — потому он последний видимый.
    expect(layout.visible.last, HomeWidgetKind.graph);
  });

  test('moveVisibleTo переставляет блок на заданную позицию', () {
    final moved = HomeLayout.standard.moveVisibleTo(0, 2);
    expect(moved.visible[0], HomeWidgetKind.tasks);
    expect(moved.visible[1], HomeWidgetKind.goals);
    expect(moved.visible[2], HomeWidgetKind.dayProgress);
    expect(moved.hidden, {HomeWidgetKind.graph});
    expect(moved.order, hasLength(HomeWidgetKind.values.length));
  });

  test('reorderVisible согласован с ReorderableListView.onReorder', () {
    // Первый блок перетащили в конец: onReorder(0, length).
    final layout = HomeLayout.standard;
    final toEnd = layout.reorderVisible(0, layout.visible.length);
    expect(toEnd.visible.last, HomeWidgetKind.dayProgress);

    // Первый блок на одну вниз: onReorder(0, 2) → встаёт после tasks.
    final down = HomeLayout.standard.reorderVisible(0, 2);
    expect(down.visible[1], HomeWidgetKind.dayProgress);

    // Третий блок наверх: onReorder(2, 0).
    final up = HomeLayout.standard.reorderVisible(2, 0);
    expect(up.visible[0], HomeWidgetKind.goals);
  });

  test('moveVisible двигает на позицию и упирается в края', () {
    final down = HomeLayout.standard.moveVisible(HomeWidgetKind.dayProgress, 1);
    expect(down.visible.indexOf(HomeWidgetKind.dayProgress), 1);

    final up = HomeLayout.standard.moveVisible(HomeWidgetKind.goals, -1);
    expect(up.visible.indexOf(HomeWidgetKind.goals), 1);

    final edgeUp = HomeLayout.standard.moveVisible(
      HomeWidgetKind.dayProgress,
      -1,
    );
    expect(edgeUp.visible.indexOf(HomeWidgetKind.dayProgress), 0);

    final edgeDown = HomeLayout.standard.moveVisible(HomeWidgetKind.stats, 1);
    expect(edgeDown.visible.indexOf(HomeWidgetKind.stats), 6);
  });

  test('скрытие и возврат блока не теряют его место', () {
    final hidden = HomeLayout.standard.setHidden(HomeWidgetKind.tasks, true);
    expect(hidden.visible.contains(HomeWidgetKind.tasks), isFalse);

    final back = hidden.setHidden(HomeWidgetKind.tasks, false);
    expect(back.visible, HomeLayout.standard.visible);
    expect(back.order, HomeLayout.standard.order);
  });
}
