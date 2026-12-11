import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'meals_dao.g.dart';

/// A recipe row with its ingredients, in order.
typedef MealWithIngredients = ({
  MealRow meal,
  List<MealIngredientRow> ingredients,
});

/// A meal-of-the-day row with its meal.
typedef DailyMealWithMeal = ({DailyMealRow daily, MealRow meal});

/// Queries for the catalogue: categories, cuisines, meals, ingredients and
/// the meal of the day.
@DriftAccessor(tables: [Categories, Areas, Meals, MealIngredients, DailyMeals])
class MealsDao extends DatabaseAccessor<AppDatabase> with _$MealsDaoMixin {
  MealsDao(super.attachedDatabase);

  // --- Categories and cuisines -------------------------------------------

  Stream<List<CategoryRow>> watchCategories() =>
      (select(categories)..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();

  Future<void> upsertCategories(List<CategoriesCompanion> rows) =>
      batch((b) => b.insertAllOnConflictUpdate(categories, rows));

  Stream<List<AreaRow>> watchAreas() =>
      (select(areas)..orderBy([(a) => OrderingTerm.asc(a.name)])).watch();

  Future<void> upsertAreas(List<AreasCompanion> rows) =>
      batch((b) => b.insertAllOnConflictUpdate(areas, rows));

  // --- Meals ---------------------------------------------------------------

  /// Inserts summary rows. On conflict only the fields present in the
  /// companion are updated (name, photo and the list key), so a summary from
  /// `filter.php` never wipes instructions that are already loaded.
  Future<void> upsertSummaries(List<MealsCompanion> rows) {
    return batch((b) {
      for (final row in rows) {
        b.insert(meals, row, onConflict: DoUpdate((_) => row));
      }
    });
  }

  /// Stores a full recipe and replaces its ingredients in one transaction,
  /// so watchers see either the old or the new recipe, never half of it.
  Future<void> upsertFullMeal(
    MealsCompanion meal,
    List<MealIngredientsCompanion> ingredients,
  ) {
    return transaction(() async {
      await into(meals).insert(meal, onConflict: DoUpdate((_) => meal));
      await (delete(
        mealIngredients,
      )..where((i) => i.mealId.equals(meal.id.value))).go();
      await batch((b) => b.insertAll(mealIngredients, ingredients));
    });
  }

  /// Meals of a category (`type == 'category'`) or cuisine (`'area'`).
  Stream<List<MealRow>> watchMealsOf(String type, String value) {
    final query = select(meals)
      ..where(
        (m) => type == 'area' ? m.area.equals(value) : m.category.equals(value),
      )
      ..orderBy([(m) => OrderingTerm.asc(m.name)]);
    return query.watch();
  }

  /// A recipe with its ingredients. The JOIN makes the stream react to
  /// changes in both tables.
  Stream<MealWithIngredients?> watchMeal(String id) {
    final query =
        select(meals).join([
            leftOuterJoin(
              mealIngredients,
              mealIngredients.mealId.equalsExp(meals.id),
            ),
          ])
          ..where(meals.id.equals(id))
          ..orderBy([OrderingTerm.asc(mealIngredients.position)]);
    return query.watch().map((rows) {
      if (rows.isEmpty) return null;
      return (
        meal: rows.first.readTable(meals),
        ingredients: [
          for (final row in rows) ?row.readTableOrNull(mealIngredients),
        ],
      );
    });
  }

  Future<MealRow?> getMeal(String id) =>
      (select(meals)..where((m) => m.id.equals(id))).getSingleOrNull();

  // --- Meal of the day ---------------------------------------------------

  /// The newest row: today's if it exists, otherwise the most recent one
  /// (ORDER BY date DESC LIMIT 1). Emits again when the background task
  /// writes a new day.
  Stream<DailyMealWithMeal?> watchLatestDailyMeal() {
    final query =
        select(dailyMeals)
            .join([innerJoin(meals, meals.id.equalsExp(dailyMeals.mealId))])
          ..orderBy([OrderingTerm.desc(dailyMeals.date)])
          ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row == null
          ? null
          : (daily: row.readTable(dailyMeals), meal: row.readTable(meals)),
    );
  }

  Future<DailyMealRow?> getDailyMeal(String date) =>
      (select(dailyMeals)..where((d) => d.date.equals(date))).getSingleOrNull();

  Future<void> upsertDailyMeal(DailyMealsCompanion row) =>
      into(dailyMeals).insertOnConflictUpdate(row);
}
