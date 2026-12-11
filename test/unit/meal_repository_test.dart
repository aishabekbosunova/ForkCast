import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/error/app_failure.dart';
import 'package:forkcast/data/api/meal_api.dart';
import 'package:forkcast/data/db/app_database.dart';
import 'package:forkcast/data/repositories/meal_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_database.dart';

class MockMealApi extends Mock implements MealApi {}

void main() {
  late AppDatabase db;
  late FakeMealApi api;
  late MealRepository repository;

  setUp(() {
    db = createTestDatabase();
    api = FakeMealApi();
    repository = MealRepository(api: api, db: db, clock: fixedNow);
  });

  test('1. refreshMeal stores the ingredients from fields 1-20, '
      'skipping empty and null ones', () async {
    await repository.refreshMeal('52772');

    final meal = await repository.watchMeal('52772').first;
    expect(meal, isNotNull);
    expect(meal!.hasDetails, isTrue);
    // The fixture fills strIngredient1..9; 10..20 are "" or null.
    expect(meal.ingredients, hasLength(9));
    expect(meal.ingredients.first, (name: 'soy sauce', measure: '3/4 cup'));
    expect(meal.ingredients.every((i) => i.name.isNotEmpty), isTrue);
  });

  test('2. searchByName turns {"meals": null} into an empty list', () async {
    final results = await repository.searchByName('zzzqqq');
    expect(results, isEmpty);
  });

  test('3. refreshMealsOf saves meals, and watchMealsOf emits them', () async {
    final stream = repository.watchMealsOf('category', 'Beef');
    expect(await stream.first, isEmpty);

    final count = await repository.refreshMealsOf('category', 'Beef');

    final meals = await repository.watchMealsOf('category', 'Beef').first;
    expect(count, greaterThan(0));
    expect(meals, hasLength(count));
  });

  test('4. upserting a summary row does not wipe saved instructions', () async {
    final full = await repository.refreshMeal('52772');
    expect(full.hasDetails, isTrue);

    // The same meal arrives again as a summary (only id, name, photo).
    await db.mealsDao.upsertSummaries([
      MealsCompanion.insert(
        id: '52772',
        name: 'Teriyaki Chicken Casserole',
        updatedAt: fixedNow(),
      ),
    ]);

    final meal = await repository.watchMeal('52772').first;
    expect(meal!.instructions, full.instructions);
    expect(meal.ingredients, hasLength(full.ingredients.length));
    expect(meal.category, 'Chicken');
  });

  test('5. a DioException with a timeout or connection error '
      'becomes NetworkFailure', () async {
    final mock = MockMealApi();
    final repo = MealRepository(api: mock, db: db, clock: fixedNow);
    final request = RequestOptions(path: 'lookup.php');

    when(() => mock.lookup(any())).thenThrow(
      DioException(
        requestOptions: request,
        type: DioExceptionType.connectionTimeout,
      ),
    );
    await expectLater(repo.refreshMeal('1'), throwsA(isA<NetworkFailure>()));

    when(() => mock.lookup(any())).thenThrow(
      DioException(
        requestOptions: request,
        type: DioExceptionType.connectionError,
      ),
    );
    await expectLater(repo.refreshMeal('1'), throwsA(isA<NetworkFailure>()));
  });

  test('lookup of an unknown id becomes NotFoundFailure', () async {
    await expectLater(
      repository.refreshMeal('1'),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('a failed refresh keeps the cached list', () async {
    await repository.refreshMealsOf('area', 'Canadian');
    api.error = DioException(
      requestOptions: RequestOptions(path: 'filter.php'),
      type: DioExceptionType.connectionError,
    );

    await expectLater(
      repository.refreshMealsOf('area', 'Canadian'),
      throwsA(isA<NetworkFailure>()),
    );
    expect(await repository.watchMealsOf('area', 'Canadian').first, isNotEmpty);
  });

  test('ingredients() maps the ingredient list to typed options', () async {
    final options = await repository.ingredients();
    expect(options, hasLength(20));
    expect(options.first.name, 'Chicken');
    expect(options.first.smallImageUrl, endsWith('/chicken-small.png'));
  });

  test(
    'searchByIngredient sends the API name and stores the results',
    () async {
      final meals = await repository.searchByIngredient('chicken breast');

      expect(api.calls, contains('filterByIngredient:chicken_breast'));
      expect(meals, isNotEmpty);
      // Stored, so a recipe opened from the results has at least its summary.
      expect(await db.mealsDao.getMeal(meals.first.id), isNotNull);
    },
  );
}
