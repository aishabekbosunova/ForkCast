import '../../domain/models/favorite.dart';
import '../db/app_database.dart';
import '../db/row_mappers.dart';

/// Undoes the last destructive action (used by "Undo" SnackBars).
typedef UndoAction = Future<void> Function();

class FavoritesRepository {
  FavoritesRepository({required this._db, required this._clock});

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// All favorites with their meals, newest first. Emits again after every
  /// change, so the Favorites tab updates without a manual refresh.
  Stream<List<Favorite>> watchFavorites() => _db.favoritesDao.watchAll().map(
    (rows) => [for (final row in rows) row.toDomain()],
  );

  Stream<bool> watchIsFavorite(String mealId) =>
      _db.favoritesDao.watchOne(mealId).map((row) => row != null);

  Future<void> add(String mealId) => _db.favoritesDao.add(mealId, _clock());

  /// Removes a favorite and returns how to put it back.
  Future<UndoAction> remove(String mealId) async {
    final removed = await _db.favoritesDao.getOne(mealId);
    await _db.favoritesDao.remove(mealId);
    return () async {
      if (removed != null) await _db.favoritesDao.restore(removed);
    };
  }

  /// Adds or removes; returns the new state.
  Future<bool> toggle(String mealId) async {
    if (await _db.favoritesDao.getOne(mealId) != null) {
      await _db.favoritesDao.remove(mealId);
      return false;
    }
    await add(mealId);
    return true;
  }
}
