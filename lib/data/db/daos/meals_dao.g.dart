// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'meals_dao.dart';

// ignore_for_file: type=lint
mixin _$MealsDaoMixin on DatabaseAccessor<AppDatabase> {
  $CategoriesTable get categories => attachedDatabase.categories;
  $AreasTable get areas => attachedDatabase.areas;
  $MealsTable get meals => attachedDatabase.meals;
  $MealIngredientsTable get mealIngredients => attachedDatabase.mealIngredients;
  $DailyMealsTable get dailyMeals => attachedDatabase.dailyMeals;
  MealsDaoManager get managers => MealsDaoManager(this);
}

class MealsDaoManager {
  final _$MealsDaoMixin _db;
  MealsDaoManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$AreasTableTableManager get areas =>
      $$AreasTableTableManager(_db.attachedDatabase, _db.areas);
  $$MealsTableTableManager get meals =>
      $$MealsTableTableManager(_db.attachedDatabase, _db.meals);
  $$MealIngredientsTableTableManager get mealIngredients =>
      $$MealIngredientsTableTableManager(
        _db.attachedDatabase,
        _db.mealIngredients,
      );
  $$DailyMealsTableTableManager get dailyMeals =>
      $$DailyMealsTableTableManager(_db.attachedDatabase, _db.dailyMeals);
}
