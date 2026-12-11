import 'package:drift/drift.dart';

import '../../domain/models/meal.dart';
import '../../domain/models/shopping_item.dart';
import '../db/app_database.dart';
import '../db/row_mappers.dart';
import 'favorites_repository.dart' show UndoAction;

class ShoppingRepository {
  ShoppingRepository({required this._db, required this._clock});

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<ShoppingItem>> watchItems() => _db.shoppingDao.watchAll().map(
    (rows) => [for (final row in rows) row.toDomain()],
  );

  /// Unbought items, for the Shopping tab badge.
  Stream<int> watchUncheckedCount() => _db.shoppingDao.watchUncheckedCount();

  Future<ShoppingItem?> getItem(int id) async {
    final row = await _db.shoppingDao.getItem(id);
    if (row == null) return null;
    final meal = row.mealId == null
        ? null
        : await _db.mealsDao.getMeal(row.mealId!);
    return (item: row, meal: meal).toDomain();
  }

  Future<int> addItem({required String name, String? measure}) =>
      _db.shoppingDao.insertItem(
        ShoppingItemsCompanion.insert(
          name: name.trim(),
          measure: Value(_blankToNull(measure)),
          createdAt: _clock(),
        ),
      );

  Future<void> updateItem(int id, {required String name, String? measure}) =>
      _db.shoppingDao.updateItem(
        id,
        ShoppingItemsCompanion(
          name: Value(name.trim()),
          measure: Value(_blankToNull(measure)),
        ),
      );

  Future<void> setChecked(int id, bool checked) => _db.shoppingDao.updateItem(
    id,
    ShoppingItemsCompanion(isChecked: Value(checked)),
  );

  /// Deletes an item and returns how to put it back.
  Future<UndoAction> delete(int id) async {
    final removed = await _db.shoppingDao.getItem(id);
    await _db.shoppingDao.deleteItem(id);
    return () async {
      if (removed != null) await _db.shoppingDao.restore(removed);
    };
  }

  Future<int> clearBought() => _db.shoppingDao.clearChecked();

  /// "Add missing to shopping list": adds the ingredients of [meal] that are
  /// not in [have], skipping the ones already on the list for this recipe, so
  /// a second tap adds nothing. Returns how many items were added.
  Future<int> addMissing(Meal meal, {required Set<String> have}) async {
    final haveLower = {for (final name in have) name.toLowerCase()};
    final onList = await _db.shoppingDao.namesForMeal(meal.id);
    final now = _clock();
    final toAdd = [
      for (final ingredient in meal.ingredients)
        if (!haveLower.contains(ingredient.name.toLowerCase()) &&
            !onList.contains(ingredient.name.toLowerCase()))
          ShoppingItemsCompanion.insert(
            name: ingredient.name,
            measure: Value(_blankToNull(ingredient.measure)),
            mealId: Value(meal.id),
            createdAt: now,
          ),
    ];
    await _db.shoppingDao.insertItems(toAdd);
    return toAdd.length;
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
