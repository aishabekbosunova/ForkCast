import 'package:dio/dio.dart';

import '../background/background_scheduler.dart';
import '../background/notification_service.dart';
import '../data/api/meal_api.dart';
import '../data/db/app_database.dart';
import '../data/prefs/settings_storage.dart';
import '../data/repositories/meal_repository.dart';

// Plain factory functions. The Riverpod providers use them, and so does the
// background task, which runs in another isolate without providers.

Dio createDio() => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ),
);

MealApi createMealApi(Dio dio) => MealApi(dio);

AppDatabase createDatabase() => AppDatabase();

SettingsStorage createSettingsStorage() => SharedPrefsSettingsStorage();

MealRepository createMealRepository({
  required MealApi api,
  required AppDatabase db,
  DateTime Function() clock = DateTime.now,
}) => MealRepository(api: api, db: db, clock: clock);

NotificationService createNotificationService() => LocalNotificationService();

BackgroundScheduler createBackgroundScheduler() => WorkmanagerScheduler();
