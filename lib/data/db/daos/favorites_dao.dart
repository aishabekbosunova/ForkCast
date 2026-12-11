import 'package:drift/drift.dart';

import '../../../domain/models/favorite.dart';
import '../app_database.dart';
import '../tables.dart';

part 'favorites_dao.g.dart';

typedef FavoriteWithMeal = ({FavoriteRow favorite, MealRow meal});

@DriftAccessor(tables: [Favorites, Meals])
class FavoritesDao extends DatabaseAccessor<AppDatabase>
    with _$FavoritesDaoMixin {
  FavoritesDao(super.attachedDatabase);

  /// Favorites JOIN meals, newest first. Reacts to both tables.
  Stream<List<FavoriteWithMeal>> watchAll() {
    final query = select(favorites).join([
      innerJoin(meals, meals.id.equalsExp(favorites.mealId)),
    ])..orderBy([OrderingTerm.desc(favorites.addedAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (favorite: row.readTable(favorites), meal: row.readTable(meals)),
      ],
    );
  }

  Stream<FavoriteRow?> watchOne(String mealId) => (select(
    favorites,
  )..where((f) => f.mealId.equals(mealId))).watchSingleOrNull();

  Future<FavoriteRow?> getOne(String mealId) => (select(
    favorites,
  )..where((f) => f.mealId.equals(mealId))).getSingleOrNull();

  Future<void> add(String mealId, DateTime now) => into(favorites).insert(
    FavoritesCompanion.insert(
      mealId: mealId,
      addedAt: now,
      status: FavoriteStatus.wantToTry,
    ),
    mode: InsertMode.insertOrIgnore,
  );

  /// Puts a removed row back exactly as it was (Undo).
  Future<void> restore(FavoriteRow row) =>
      into(favorites).insert(row, mode: InsertMode.insertOrReplace);

  Future<void> remove(String mealId) =>
      (delete(favorites)..where((f) => f.mealId.equals(mealId))).go();

  /// Saves a review. Creates the favorite if the meal was not saved yet;
  /// either way its status becomes Cooked.
  Future<void> saveReview(
    String mealId, {
    required int rating,
    required DateTime cookedOn,
    required String? note,
    required DateTime now,
  }) => into(favorites).insert(
    FavoritesCompanion.insert(
      mealId: mealId,
      addedAt: now,
      status: FavoriteStatus.cooked,
      rating: Value(rating),
      note: Value(note),
      cookedOn: Value(cookedOn),
    ),
    onConflict: DoUpdate(
      (_) => FavoritesCompanion(
        status: const Value(FavoriteStatus.cooked),
        rating: Value(rating),
        note: Value(note),
        cookedOn: Value(cookedOn),
      ),
    ),
  );

  /// Removes the review; the meal stays in favorites as "Want to try".
  Future<void> deleteReview(String mealId) =>
      (update(favorites)..where((f) => f.mealId.equals(mealId))).write(
        const FavoritesCompanion(
          status: Value(FavoriteStatus.wantToTry),
          rating: Value(null),
          note: Value(null),
          cookedOn: Value(null),
        ),
      );
}
