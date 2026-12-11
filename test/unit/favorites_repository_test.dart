import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/data/repositories/favorites_repository.dart';
import 'package:forkcast/data/repositories/meal_repository.dart';
import 'package:forkcast/domain/models/favorite.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_database.dart';

void main() {
  late FavoritesRepository favorites;

  setUp(() async {
    final db = createTestDatabase();
    favorites = FavoritesRepository(db: db, clock: fixedNow);
    // The meal must exist (foreign key).
    await MealRepository(
      api: FakeMealApi(),
      db: db,
      clock: fixedNow,
    ).refreshMeal('52772');
  });

  test('saving a review adds the meal to favorites as Cooked', () async {
    await favorites.saveReview(
      '52772',
      Review(rating: 4, cookedOn: DateTime(2026, 12, 10, 18, 30), note: '  '),
    );

    final saved = (await favorites.watchFavorites().first).single;
    expect(saved.status, FavoriteStatus.cooked);
    expect(saved.rating, 4);
    expect(saved.cookedOn, DateTime(2026, 12, 10)); // date only
    expect(saved.note, isNull); // blank note is not stored
    expect(await favorites.watchState('52772').first, (
      isFavorite: true,
      hasReview: true,
    ));
  });

  test('editing keeps the favorite, deleting keeps the meal saved', () async {
    await favorites.add('52772');
    final addedAt = (await favorites.watchFavorites().first).single.addedAt;

    await favorites.saveReview(
      '52772',
      Review(rating: 5, cookedOn: DateTime(2026, 12, 11), note: 'Great'),
    );
    final review = await favorites.getReview('52772');
    expect(review?.rating, 5);
    expect(review?.note, 'Great');
    expect((await favorites.watchFavorites().first).single.addedAt, addedAt);

    await favorites.deleteReview('52772');
    final after = (await favorites.watchFavorites().first).single;
    expect(after.hasReview, isFalse);
    expect(after.status, FavoriteStatus.wantToTry);
    expect(await favorites.getReview('52772'), isNull);
  });
}
