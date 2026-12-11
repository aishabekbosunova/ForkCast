// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:forkcast/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // Real rows: everything a v1 user had must survive the upgrade, and the
  // new review fields start empty.
  test(
    'migration from v1 to v2 keeps meals, favorites and the shopping list',
    () async {
      const added = 1765530000; // seconds since epoch, as drift stores it
      const meal = v1.MealsData(
        id: '52772',
        name: 'Teriyaki Chicken Casserole',
        thumbUrl: 'https://www.themealdb.com/images/media/meals/x.jpg',
        category: 'Chicken',
        area: 'Japanese',
        instructions: 'Preheat oven to 350F.',
        detailsLoaded: 1,
        updatedAt: added,
      );
      const ingredient = v1.MealIngredientsData(
        mealId: '52772',
        position: 1,
        name: 'soy sauce',
        measure: '3/4 cup',
      );
      const favorite = v1.FavoritesData(
        mealId: '52772',
        addedAt: added,
        status: 'wantToTry',
      );
      const item = v1.ShoppingItemsData(
        id: 1,
        name: 'soy sauce',
        measure: '3/4 cup',
        mealId: '52772',
        isChecked: 0,
        createdAt: added,
      );

      await verifier.testWithDataIntegrity(
        oldVersion: 1,
        newVersion: 2,
        createOld: v1.DatabaseAtV1.new,
        createNew: v2.DatabaseAtV2.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insert(oldDb.meals, meal);
          batch.insert(oldDb.mealIngredients, ingredient);
          batch.insert(oldDb.favorites, favorite);
          batch.insert(oldDb.shoppingItems, item);
        },
        validateItems: (newDb) async {
          expect(await newDb.select(newDb.meals).get(), [
            const v2.MealsData(
              id: '52772',
              name: 'Teriyaki Chicken Casserole',
              thumbUrl: 'https://www.themealdb.com/images/media/meals/x.jpg',
              category: 'Chicken',
              area: 'Japanese',
              instructions: 'Preheat oven to 350F.',
              detailsLoaded: 1,
              updatedAt: added,
            ),
          ]);
          expect(await newDb.select(newDb.mealIngredients).get(), hasLength(1));
          expect(await newDb.select(newDb.favorites).get(), [
            const v2.FavoritesData(
              mealId: '52772',
              addedAt: added,
              status: 'wantToTry',
            ),
          ]);
          expect(await newDb.select(newDb.shoppingItems).get(), hasLength(1));
          expect(await newDb.select(newDb.dailyMeals).get(), isEmpty);
        },
      );
    },
  );
}
