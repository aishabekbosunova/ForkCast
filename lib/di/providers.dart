import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../background/background_scheduler.dart';
import '../background/notification_service.dart';
import '../data/api/meal_api.dart';
import '../data/db/app_database.dart';
import '../data/prefs/settings_storage.dart';
import '../data/repositories/favorites_repository.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/shopping_repository.dart';
import 'factories.dart';

// The dependency graph. Nothing below the UI is constructed anywhere else;
// tests replace any node with `ProviderScope(overrides: ...)` or
// `ProviderContainer(overrides: ...)`.

/// The current time. Replaced with a fixed clock in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final dioProvider = Provider<Dio>((ref) {
  final dio = createDio();
  ref.onDispose(dio.close);
  return dio;
});

final mealApiProvider = Provider<MealApi>(
  (ref) => createMealApi(ref.watch(dioProvider)),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = createDatabase();
  ref.onDispose(db.close);
  return db;
});

final settingsStorageProvider = Provider<SettingsStorage>(
  (ref) => createSettingsStorage(),
);

final mealRepositoryProvider = Provider<MealRepository>(
  (ref) => createMealRepository(
    api: ref.watch(mealApiProvider),
    db: ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(
    db: ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => ShoppingRepository(
    db: ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(settingsStorageProvider)),
);

/// Initialised in main() before runApp (with the tap handler).
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => createNotificationService(),
);

final backgroundSchedulerProvider = Provider<BackgroundScheduler>(
  (ref) => createBackgroundScheduler(),
);
