import 'package:drift/drift.dart';

import '../../domain/models/favorite.dart';

// Schema v2 (v1 + daily_meals + review fields). The data classes get a `Row` suffix so they never clash with the
// domain models (Category, Meal, ...); repositories map rows to models.

/// Category cache for Home and airplane mode.
@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get name => text()();
  TextColumn get thumbUrl => text().nullable()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {name};
}

/// Cuisine (area) list for Home and airplane mode.
@DataClassName('AreaRow')
class Areas extends Table {
  TextColumn get name => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {name};
}

/// Meal cache. Summary rows from `filter.php` have only id, name and photo;
/// `lookup.php` completes them and sets [detailsLoaded].
@DataClassName('MealRow')
class Meals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get thumbUrl => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get area => text().nullable()();
  TextColumn get instructions => text().nullable()();
  BoolColumn get detailsLoaded =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Recipe ingredients, one-to-many with [Meals].
@DataClassName('MealIngredientRow')
class MealIngredients extends Table {
  TextColumn get mealId =>
      text().references(Meals, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get name => text()();
  TextColumn get measure => text()();

  @override
  Set<Column> get primaryKey => {mealId, position};
}

/// Saved meals and their reviews. The review columns came in schema v2.
@DataClassName('FavoriteRow')
class Favorites extends Table {
  TextColumn get mealId =>
      text().references(Meals, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get addedAt => dateTime()();
  TextColumn get status => textEnum<FavoriteStatus>()();

  /// 1..5; null while there is no review.
  // The CHECK refers to the column itself (drift's documented pattern).
  IntColumn get rating =>
      // ignore: recursive_getters
      integer().nullable().check(rating.isBetweenValues(1, 5))();
  TextColumn get note => text().withLength(max: 500).nullable()();
  DateTimeColumn get cookedOn => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {mealId};
}

/// The shopping list. [mealId] is null for items added by hand.
@DataClassName('ShoppingItemRow')
class ShoppingItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get measure => text().nullable()();
  TextColumn get mealId =>
      text().nullable().references(Meals, #id, onDelete: KeyAction.setNull)();
  BoolColumn get isChecked => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

/// Meal of the day history (schema v2). Written by the background task, or
/// by the app itself when today's row is missing.
@DataClassName('DailyMealRow')
class DailyMeals extends Table {
  /// `YYYY-MM-DD` in local time.
  TextColumn get date => text().withLength(min: 10, max: 10)();
  TextColumn get mealId =>
      text().references(Meals, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {date};
}
