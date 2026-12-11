import 'package:drift/drift.dart';

import '../../domain/models/category.dart';
import '../../domain/models/daily_meal.dart';
import '../../domain/models/favorite.dart';
import '../../domain/models/meal.dart';
import '../../domain/models/shopping_item.dart';
import 'app_database.dart';
import 'daos/favorites_dao.dart';
import 'daos/meals_dao.dart';
import 'daos/shopping_dao.dart';

// Database row <-> domain model mapping (Dart 3 extensions).

extension CategoryRowMapper on CategoryRow {
  Category toDomain() =>
      Category(name: name, thumbUrl: thumbUrl, description: description);
}

extension MealRowMapper on MealRow {
  MealSummary toSummary() =>
      MealSummary(id: id, name: name, thumbUrl: thumbUrl);
}

extension DailyMealWithMealMapper on DailyMealWithMeal {
  DailyMeal toDomain() => DailyMeal(
    day: DateTime.parse(daily.date),
    meal: Meal(
      id: meal.id,
      name: meal.name,
      thumbUrl: meal.thumbUrl,
      category: meal.category,
      area: meal.area,
    ),
    fetchedAt: daily.fetchedAt,
  );
}

extension MealWithIngredientsMapper on MealWithIngredients {
  Meal toDomain() => Meal(
    id: meal.id,
    name: meal.name,
    thumbUrl: meal.thumbUrl,
    category: meal.category,
    area: meal.area,
    instructions: meal.detailsLoaded ? meal.instructions : null,
    ingredients: [
      for (final i in ingredients) (name: i.name, measure: i.measure),
    ],
  );
}

extension FavoriteWithMealMapper on FavoriteWithMeal {
  Favorite toDomain() => Favorite(
    meal: meal.toSummary(),
    addedAt: favorite.addedAt,
    status: favorite.status,
    rating: favorite.rating,
    note: favorite.note,
    cookedOn: favorite.cookedOn,
  );
}

extension ShoppingItemWithMealMapper on ShoppingItemWithMeal {
  ShoppingItem toDomain() => ShoppingItem(
    id: item.id,
    name: item.name,
    measure: item.measure,
    isChecked: item.isChecked,
    createdAt: item.createdAt,
    mealId: item.mealId,
    mealName: meal?.name,
  );
}

extension MealToCompanion on Meal {
  /// A full recipe row (instructions loaded).
  MealsCompanion toCompanion(DateTime now) => MealsCompanion(
    id: Value(id),
    name: Value(name),
    thumbUrl: Value(thumbUrl),
    category: Value(category),
    area: Value(area),
    instructions: Value(instructions),
    detailsLoaded: const Value(true),
    updatedAt: Value(now),
  );

  List<MealIngredientsCompanion> ingredientCompanions() => [
    for (final (index, i) in ingredients.indexed)
      MealIngredientsCompanion.insert(
        mealId: id,
        position: index,
        name: i.name,
        measure: i.measure,
      ),
  ];
}

extension MealSummaryToCompanion on MealSummary {
  /// A summary row: only the fields given here are written on conflict, so
  /// instructions loaded earlier stay untouched.
  MealsCompanion toSummaryCompanion(
    DateTime now, {
    String? category,
    String? area,
  }) => MealsCompanion(
    id: Value(id),
    name: Value(name),
    thumbUrl: Value(thumbUrl),
    category: category == null ? const Value.absent() : Value(category),
    area: area == null ? const Value.absent() : Value(area),
    updatedAt: Value(now),
  );
}
