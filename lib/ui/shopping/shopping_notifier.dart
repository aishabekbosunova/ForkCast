import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/models/shopping_item.dart';
import '../../domain/models/undo_action.dart';

/// Items of one recipe, or the "Other" group (mealId null) for manual ones.
class ShoppingGroup {
  const ShoppingGroup({required this.title, required this.items, this.mealId});

  final String title;
  final String? mealId;
  final List<ShoppingItem> items;
}

/// Groups by recipe in the order recipes were first added; "Other" last.
List<ShoppingGroup> groupShoppingItems(List<ShoppingItem> items) {
  final byMeal = <String, List<ShoppingItem>>{};
  final names = <String, String>{};
  final other = <ShoppingItem>[];
  for (final item in items) {
    final mealId = item.mealId;
    if (mealId == null) {
      other.add(item);
      continue;
    }
    (byMeal[mealId] ??= []).add(item);
    names[mealId] = item.mealName ?? 'Recipe';
  }
  return [
    for (final MapEntry(key: id, value: list) in byMeal.entries)
      ShoppingGroup(title: names[id]!, mealId: id, items: list),
    if (other.isNotEmpty) ShoppingGroup(title: 'Other', items: other),
  ];
}

/// State holder of the Shopping tab.
class ShoppingNotifier extends Notifier<AsyncValue<List<ShoppingGroup>>> {
  @override
  AsyncValue<List<ShoppingGroup>> build() {
    final subscription = ref
        .watch(shoppingRepositoryProvider)
        .watchItems()
        .listen(
          (items) => state = AsyncData(groupShoppingItems(items)),
          onError: (Object e, StackTrace s) => state = AsyncError(e, s),
        );
    ref.onDispose(subscription.cancel);
    return const AsyncLoading();
  }

  bool get hasBought =>
      state.value?.any((g) => g.items.any((i) => i.isChecked)) ?? false;

  Future<void> setChecked(int id, bool checked) =>
      ref.read(shoppingRepositoryProvider).setChecked(id, checked);

  Future<UndoAction> delete(int id) =>
      ref.read(shoppingRepositoryProvider).delete(id);

  Future<int> clearBought() =>
      ref.read(shoppingRepositoryProvider).clearBought();
}

final shoppingNotifierProvider =
    NotifierProvider<ShoppingNotifier, AsyncValue<List<ShoppingGroup>>>(
      ShoppingNotifier.new,
    );

/// Number of unbought items for the tab badge. An app-wide value, not a
/// screen's state, so a StreamProvider (documentation section 6).
final uncheckedCountProvider = StreamProvider<int>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchUncheckedCount(),
);
