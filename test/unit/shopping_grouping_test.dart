import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/domain/models/shopping_item.dart';
import 'package:forkcast/ui/shopping/shopping_notifier.dart';

ShoppingItem _item(int id, {String? mealId, String? mealName}) => ShoppingItem(
  id: id,
  name: 'Item $id',
  isChecked: false,
  createdAt: DateTime(2026, 12, 12),
  mealId: mealId,
  mealName: mealName,
);

void main() {
  test('items are grouped by recipe in order, manual items go to "Other"', () {
    final groups = groupShoppingItems([
      _item(1, mealId: '52772', mealName: 'Teriyaki Chicken'),
      _item(2),
      _item(3, mealId: '52874', mealName: 'Beef Wellington'),
      _item(4, mealId: '52772', mealName: 'Teriyaki Chicken'),
    ]);

    expect(groups.map((g) => g.title), [
      'Teriyaki Chicken',
      'Beef Wellington',
      'Other',
    ]);
    expect(groups.first.items.map((i) => i.id), [1, 4]);
    expect(groups.last.mealId, isNull);
  });
}
