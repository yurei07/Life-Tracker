import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/features/today/domain/home_layout.dart';

const _homeLayoutKey = 'home.layout.v1';

/// Порядок и видимость блоков главного экрана — хранятся локально,
/// на устройстве (SharedPreferences), и не синхронизируются.
class HomeLayoutController extends Notifier<HomeLayout> {
  @override
  HomeLayout build() {
    return HomeLayout.fromRaw(
      ref.read(sharedPreferencesProvider).getString(_homeLayoutKey),
    );
  }

  /// Сохранял ли пользователь свою раскладку.
  bool get isCustomized =>
      ref.read(sharedPreferencesProvider).getString(_homeLayoutKey) != null;

  /// Перестановка перетаскиванием (координаты ReorderableListView).
  Future<void> reorder(int oldIndex, int newIndex) =>
      _apply(state.reorderVisible(oldIndex, newIndex));

  Future<void> move(HomeWidgetKind kind, int delta) =>
      _apply(state.moveVisible(kind, delta));

  Future<void> setHidden(HomeWidgetKind kind, bool value) =>
      _apply(state.setHidden(kind, value));

  Future<void> reset() => _apply(HomeLayout.standard);

  Future<void> _apply(HomeLayout next) async {
    if (next == state) return;
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_homeLayoutKey, next.toRaw());
  }
}

final homeLayoutProvider =
    NotifierProvider<HomeLayoutController, HomeLayout>(
      HomeLayoutController.new,
    );
