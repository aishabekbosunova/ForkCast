import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'shopping_dao.g.dart';

typedef ShoppingItemWithMeal = ({ShoppingItemRow item, MealRow? meal});

@DriftAccessor(tables: [ShoppingItems, Meals])
class ShoppingDao extends DatabaseAccessor<AppDatabase>
    with _$ShoppingDaoMixin {
  ShoppingDao(super.attachedDatabase);

  /// Shopping items LEFT JOIN meals (for the group name), oldest first.
  Stream<List<ShoppingItemWithMeal>> watchAll() {
    final query = select(shoppingItems).join([
      leftOuterJoin(meals, meals.id.equalsExp(shoppingItems.mealId)),
    ])..orderBy([OrderingTerm.asc(shoppingItems.createdAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (
            item: row.readTable(shoppingItems),
            meal: row.readTableOrNull(meals),
          ),
      ],
    );
  }

  /// Number of items not bought yet, for the tab badge.
  Stream<int> watchUncheckedCount() {
    final count = shoppingItems.id.count();
    final query = selectOnly(shoppingItems)
      ..addColumns([count])
      ..where(shoppingItems.isChecked.equals(false));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<ShoppingItemRow?> getItem(int id) =>
      (select(shoppingItems)..where((i) => i.id.equals(id))).getSingleOrNull();

  /// Names already on the list for one recipe (lower-case), used to avoid
  /// duplicates when "Add missing" is tapped twice.
  Future<Set<String>> namesForMeal(String mealId) async {
    final rows = await (select(
      shoppingItems,
    )..where((i) => i.mealId.equals(mealId))).get();
    return {for (final row in rows) row.name.toLowerCase()};
  }

  Future<int> insertItem(ShoppingItemsCompanion item) =>
      into(shoppingItems).insert(item);

  Future<void> insertItems(List<ShoppingItemsCompanion> items) =>
      batch((b) => b.insertAll(shoppingItems, items));

  Future<void> updateItem(int id, ShoppingItemsCompanion changes) =>
      (update(shoppingItems)..where((i) => i.id.equals(id))).write(changes);

  Future<void> deleteItem(int id) =>
      (delete(shoppingItems)..where((i) => i.id.equals(id))).go();

  Future<void> restore(ShoppingItemRow row) =>
      into(shoppingItems).insert(row, mode: InsertMode.insertOrReplace);

  Future<int> clearChecked() =>
      (delete(shoppingItems)..where((i) => i.isChecked.equals(true))).go();
}
