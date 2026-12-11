import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/data/repositories/meal_repository.dart';
import 'package:forkcast/data/repositories/shopping_repository.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_database.dart';

void main() {
  test('6. addMissing adds only unchecked ingredients '
      'and does not duplicate them on a second tap', () async {
    final db = createTestDatabase();
    final meals = MealRepository(api: FakeMealApi(), db: db, clock: fixedNow);
    final shopping = ShoppingRepository(db: db, clock: fixedNow);
    final meal = await meals.refreshMeal('52772');

    // The user already has soy sauce and water.
    final added = await shopping.addMissing(meal, have: {'soy sauce', 'Water'});
    final second = await shopping.addMissing(
      meal,
      have: {'soy sauce', 'Water'},
    );

    final items = await shopping.watchItems().first;
    expect(added, meal.ingredients.length - 2);
    expect(second, 0);
    expect(items, hasLength(added));
    expect(items.map((i) => i.name), isNot(contains('soy sauce')));
    expect(items.first.mealName, 'Teriyaki Chicken Casserole');
    expect(await shopping.watchUncheckedCount().first, added);
  });

  test('delete returns an undo that restores the item', () async {
    final db = createTestDatabase();
    final shopping = ShoppingRepository(db: db, clock: fixedNow);
    final id = await shopping.addItem(name: 'Milk', measure: '1 l');

    final undo = await shopping.delete(id);
    expect(await shopping.watchItems().first, isEmpty);

    await undo();
    final items = await shopping.watchItems().first;
    expect(items.single.name, 'Milk');
  });
}
