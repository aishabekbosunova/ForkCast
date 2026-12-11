import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/background/daily_meal_task.dart';
import 'package:forkcast/data/repositories/meal_repository.dart';

import '../fakes/fake_background.dart';
import '../fakes/fake_meal_api.dart';
import '../fakes/test_database.dart';

void main() {
  late FakeMealApi api;
  late MealRepository repository;

  setUp(() {
    api = FakeMealApi();
    repository = MealRepository(
      api: api,
      db: createTestDatabase(),
      clock: fixedNow,
    );
  });

  test("stores today's meal and notifies with the meal id", () async {
    final notifications = FakeNotificationService();

    final done = await runDailyMealTask(
      repository: repository,
      notifications: notifications,
    );

    expect(done, isTrue);
    final latest = await repository.watchLatestDailyMeal().first;
    expect(notifications.shown, [latest!.meal.id]);
  });

  test('without permission the database is still updated', () async {
    final notifications = FakeNotificationService(granted: false);

    expect(
      await runDailyMealTask(
        repository: repository,
        notifications: notifications,
      ),
      isTrue,
    );
    expect(notifications.shown, isEmpty);
    expect(await repository.watchLatestDailyMeal().first, isNotNull);
  });

  test('a network error asks WorkManager to retry', () async {
    api.error = DioException(
      requestOptions: RequestOptions(path: 'random.php'),
      type: DioExceptionType.connectionTimeout,
    );
    final notifications = FakeNotificationService();

    expect(
      await runDailyMealTask(
        repository: repository,
        notifications: notifications,
      ),
      isFalse,
    );
    expect(notifications.shown, isEmpty);
  });

  test('the manual run fetches a new meal even if today has one', () async {
    final notifications = FakeNotificationService();
    await runDailyMealTask(
      repository: repository,
      notifications: notifications,
    );
    await runDailyMealTask(
      repository: repository,
      notifications: notifications,
      replaceToday: true,
    );
    expect(api.calls.where((c) => c == 'random'), hasLength(2));
  });
}
