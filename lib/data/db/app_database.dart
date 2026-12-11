import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/favorite.dart';
import 'app_database.steps.dart';
import 'daos/favorites_dao.dart';
import 'daos/meals_dao.dart';
import 'daos/shopping_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The local database: the single source of truth for every list in the app.
@DriftDatabase(
  tables: [
    Categories,
    Areas,
    Meals,
    MealIngredients,
    Favorites,
    ShoppingItems,
    DailyMeals,
  ],
  daos: [MealsDao, FavoritesDao, ShoppingDao],
)
class AppDatabase extends _$AppDatabase {
  /// Pass an executor in tests (`NativeDatabase.memory()`); the app uses the
  /// default file database.
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openDefault());

  /// The app and the background task (another isolate) share one database
  /// connection, so their writes never conflict and the open app sees the
  /// background task's write right away.
  static QueryExecutor _openDefault() => driftDatabase(
    name: 'forkcast',
    native: const DriftNativeOptions(shareAcrossIsolates: true),
  );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // One step per version, generated from the saved schemas
    // (drift_schemas/). Checked by test/drift/app_database/migration_test.dart.
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.dailyMeals);
        await m.addColumn(schema.favorites, schema.favorites.rating);
        await m.addColumn(schema.favorites, schema.favorites.note);
        await m.addColumn(schema.favorites, schema.favorites.cookedOn);
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
