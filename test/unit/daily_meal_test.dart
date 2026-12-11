import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/error/app_failure.dart';
import 'package:forkcast/data/db/app_database.dart';
import 'package:forkcast/data/repositories/meal_repository.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_database.dart';

void main() {
  late AppDatabase db;
  late FakeMealApi api;

  setUp(() {
    db = createTestDatabase();
    api = FakeMealApi();
  });

  MealRepository repositoryAt(DateTime now) =>
      MealRepository(api: api, db: db, clock: () => now);

  test('10. watchLatestDailyMeal returns the most recent row '
      'when there is none for today', () async {
    // Two days ago the meal of the day was fetched...
    final twoDaysAgo = DateTime(2026, 12, 10, 9);
    await repositoryAt(twoDaysAgo).refreshDailyMeal();

    // ...and today the network is down.
    final today = repositoryAt(DateTime(2026, 12, 12, 9));
    api.error = DioException(
      requestOptions: RequestOptions(path: 'random.php'),
      type: DioExceptionType.connectionError,
    );
    await expectLater(today.refreshDailyMeal(), throwsA(isA<NetworkFailure>()));

    final latest = await today.watchLatestDailyMeal().first;
    expect(latest, isNotNull);
    expect(latest!.day, DateTime(2026, 12, 10));
    expect(latest.isFor(DateTime(2026, 12, 12)), isFalse);
    expect(latest.meal.name, isNotEmpty);
  });

  test('an existing row for today is kept, not replaced', () async {
    final repository = repositoryAt(DateTime(2026, 12, 12, 9));
    final first = await repository.refreshDailyMeal();
    final again = await repository.refreshDailyMeal();

    expect(api.calls.where((c) => c == 'random'), hasLength(1));
    expect(again.meal.id, first.meal.id);
    // The full recipe was stored, so the card opens offline.
    expect(
      (await repository.watchMeal(first.meal.id).first)!.hasDetails,
      isTrue,
    );
  });

  test('the table is empty before the first fetch', () async {
    expect(
      await repositoryAt(DateTime(2026, 12, 12)).watchLatestDailyMeal().first,
      isNull,
    );
  });

  test('dayKey pads month and day', () {
    expect(MealRepository.dayKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });
}
