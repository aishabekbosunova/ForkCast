import 'package:drift/drift.dart';

import '../../core/error/app_failure.dart';
import '../../domain/models/category.dart';
import '../../domain/models/meal.dart';
import '../api/dto/mappers.dart';
import '../api/meal_api.dart';
import '../db/app_database.dart';
import '../db/row_mappers.dart';
import 'guard_request.dart';

/// The single source of truth for the catalogue.
///
/// Offline-first: screens watch the database (`watch...` methods); `refresh...`
/// methods fetch from the API and upsert into the database, which makes the
/// watchers emit the new data. A refresh throws an [AppFailure] when the
/// network call fails; the cached data stays.
class MealRepository {
  MealRepository({required this._api, required this._db, required this._clock});

  final MealApi _api;
  final AppDatabase _db;
  final DateTime Function() _clock;

  // --- Categories and cuisines -------------------------------------------

  Stream<List<Category>> watchCategories() => _db.mealsDao
      .watchCategories()
      .map((rows) => [for (final row in rows) row.toDomain()]);

  Future<void> refreshCategories() async {
    final response = await guardRequest(_api.categories);
    final now = _clock();
    await _db.mealsDao.upsertCategories([
      for (final dto in response.categories ?? const [])
        CategoriesCompanion.insert(
          name: dto.name,
          thumbUrl: Value(dto.thumbUrl),
          description: Value(dto.description),
          updatedAt: now,
        ),
    ]);
  }

  Stream<List<String>> watchAreas() => _db.mealsDao.watchAreas().map(
    (rows) => [for (final row in rows) row.name],
  );

  Future<void> refreshAreas() async {
    final response = await guardRequest(() => _api.areas());
    final now = _clock();
    await _db.mealsDao.upsertAreas([
      for (final dto in response.areas ?? const [])
        AreasCompanion.insert(name: dto.name, updatedAt: now),
    ]);
  }

  // --- Meal lists ----------------------------------------------------------

  /// Meals of a category (`type == 'category'`) or a cuisine (`'area'`).
  Stream<List<MealSummary>> watchMealsOf(String type, String value) => _db
      .mealsDao
      .watchMealsOf(type, value)
      .map((rows) => [for (final row in rows) row.toSummary()]);

  /// Fetches a category or cuisine list and stores it. `filter.php` does not
  /// repeat the category in its results, so the repository writes the one it
  /// asked for. Returns how many meals arrived.
  Future<int> refreshMealsOf(String type, String value) async {
    final response = await guardRequest(
      () => type == 'area'
          ? _api.filterByArea(value)
          : _api.filterByCategory(value),
    );
    final meals = response.meals ?? const [];
    final now = _clock();
    await _db.mealsDao.upsertSummaries([
      for (final dto in meals)
        dto.toDomain().toSummaryCompanion(
          now,
          category: type == 'category' ? value : null,
          area: type == 'area' ? value : null,
        ),
    ]);
    return meals.length;
  }

  // --- One recipe ------------------------------------------------------------

  /// A recipe from the database; null when it is not stored at all.
  /// [Meal.hasDetails] is false while only the summary is stored.
  Stream<Meal?> watchMeal(String id) =>
      _db.mealsDao.watchMeal(id).map((row) => row?.toDomain());

  /// Loads the full recipe with `lookup.php` and stores it.
  Future<Meal> refreshMeal(String id) async {
    final response = await guardRequest(() => _api.lookup(id));
    final dto = response.meals?.firstOrNull;
    if (dto == null) throw const NotFoundFailure();
    final meal = dto.toDomain();
    await _saveFullMeal(meal);
    return meal;
  }

  Future<void> _saveFullMeal(Meal meal) => _db.mealsDao.upsertFullMeal(
    meal.toCompanion(_clock()),
    meal.ingredientCompanions(),
  );

  // --- Search (online only) ------------------------------------------------

  /// Search by name. `"meals": null` (nothing found) becomes an empty list.
  /// Results are full recipes and are stored, so a recipe opened from the
  /// results also works offline.
  Future<List<Meal>> searchByName(String query) async {
    final response = await guardRequest(() => _api.searchByName(query));
    final meals = [...?response.meals?.map((dto) => dto.toDomain())];
    for (final meal in meals) {
      await _saveFullMeal(meal);
    }
    return meals;
  }

  Future<List<IngredientOption>> ingredients() async {
    final response = await guardRequest(() => _api.ingredients());
    return [for (final dto in response.ingredients ?? const []) dto.toDomain()];
  }

  /// Meals that contain one ingredient (summary only, stored for offline).
  Future<List<MealSummary>> searchByIngredient(String ingredient) async {
    final apiName = ingredient.trim().replaceAll(' ', '_');
    final response = await guardRequest(() => _api.filterByIngredient(apiName));
    final meals = [...?response.meals?.map((dto) => dto.toDomain())];
    final now = _clock();
    await _db.mealsDao.upsertSummaries([
      for (final meal in meals) meal.toSummaryCompanion(now),
    ]);
    return meals;
  }
}
