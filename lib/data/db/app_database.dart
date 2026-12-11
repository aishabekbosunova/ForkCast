import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/favorite.dart';
import 'daos/favorites_dao.dart';
import 'daos/meals_dao.dart';
import 'daos/shopping_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The local database: the single source of truth for every list in the app.
@DriftDatabase(
  tables: [Categories, Areas, Meals, MealIngredients, Favorites, ShoppingItems],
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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
