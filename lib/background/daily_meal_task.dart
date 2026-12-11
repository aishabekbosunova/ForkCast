import '../core/error/app_failure.dart';
import '../data/repositories/meal_repository.dart';
import '../di/factories.dart';
import 'notification_service.dart';

/// The work of the Meal of the day task, with its dependencies passed in so
/// it can be tested without WorkManager.
///
/// Returns true when done, false when WorkManager should retry later
/// (network or server trouble).
Future<bool> runDailyMealTask({
  required MealRepository repository,
  required NotificationService notifications,
  bool replaceToday = false,
}) async {
  try {
    final daily = await repository.refreshDailyMeal(replaceToday: replaceToday);
    // The database is updated either way; the notification only if allowed.
    if (await notifications.isPermissionGranted()) {
      await notifications.showDailyMeal(
        mealId: daily.meal.id,
        name: daily.meal.name,
      );
    }
    return true;
  } on NetworkFailure {
    return false;
  } on ServerFailure {
    return false;
  } on AppFailure {
    // Not found and the like: retrying will not help.
    return true;
  }
}

/// Entry point used by the callback dispatcher in the background isolate.
/// Riverpod is not available there, so the dependencies come from the same
/// factory functions the providers use. The database is closed at the end.
Future<bool> runDailyMealTaskInBackground({bool replaceToday = false}) async {
  final dio = createDio();
  final db = createDatabase();
  try {
    final notifications = createNotificationService();
    await notifications.initialize();
    return await runDailyMealTask(
      repository: createMealRepository(api: createMealApi(dio), db: db),
      notifications: notifications,
      replaceToday: replaceToday,
    );
  } finally {
    await db.close();
    dio.close();
  }
}
