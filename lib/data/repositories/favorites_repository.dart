import '../../domain/models/favorite.dart';
import '../../domain/models/undo_action.dart';

export '../../domain/models/undo_action.dart';
import '../db/app_database.dart';
import '../db/row_mappers.dart';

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

  /// Saved or not, and reviewed or not ("Leave" vs "Edit review").
  Stream<FavoriteState> watchState(String mealId) => _db.favoritesDao
      .watchOne(mealId)
      .map((row) => (isFavorite: row != null, hasReview: row?.rating != null));

  /// The saved review of a meal; null when there is none.
  Future<Review?> getReview(String mealId) async {
    final row = await _db.favoritesDao.getOne(mealId);
    final rating = row?.rating;
    if (row == null || rating == null) return null;
    return Review(
      rating: rating,
      cookedOn: row.cookedOn ?? row.addedAt,
      note: row.note,
    );
  }

  Future<void> saveReview(String mealId, Review review) {
    final note = review.note?.trim();
    return _db.favoritesDao.saveReview(
      mealId,
      rating: review.rating,
      cookedOn: DateTime(
        review.cookedOn.year,
        review.cookedOn.month,
        review.cookedOn.day,
      ),
      note: (note == null || note.isEmpty) ? null : note,
      now: _clock(),
    );
  }

  Future<void> deleteReview(String mealId) =>
      _db.favoritesDao.deleteReview(mealId);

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
