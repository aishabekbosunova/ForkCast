import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/daily_meal.dart';

/// The settings read in main() before runApp. Overridden there (and in
/// tests); the default is only used when nothing was loaded.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

/// State holder of Settings and the source of the app's theme mode.
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> setThemeMode(AppThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
  }

  /// On: asks for notification permission (Android 13+) and registers the
  /// daily task. Off: cancels it. Declining the permission still keeps the
  /// task: it updates the database, only the notification is skipped.
  Future<void> setDailyMealEnabled(bool enabled) async {
    state = state.copyWith(dailyMealEnabled: enabled);
    await ref.read(settingsRepositoryProvider).setDailyMealEnabled(enabled);
    final scheduler = ref.read(backgroundSchedulerProvider);
    if (enabled) {
      await ref.read(notificationPermissionProvider.notifier).request();
      await scheduler.schedule(wifiOnly: state.wifiOnly);
    } else {
      await scheduler.cancel();
    }
  }

  /// Re-registers the running task with the new network constraint.
  Future<void> setWifiOnly(bool wifiOnly) async {
    state = state.copyWith(wifiOnly: wifiOnly);
    await ref.read(settingsRepositoryProvider).setWifiOnly(wifiOnly);
    if (state.dailyMealEnabled) {
      await ref
          .read(backgroundSchedulerProvider)
          .reschedule(wifiOnly: wifiOnly);
    }
  }

  /// "Refresh meal of the day now": the same task, once, within seconds.
  Future<void> refreshDailyMealNow() =>
      ref.read(backgroundSchedulerProvider).runNow();
}

/// Whether the app may show notifications. Re-checked when the app returns
/// to the foreground, since the user may change it in system settings.
class NotificationPermissionNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() =>
      ref.read(notificationServiceProvider).isPermissionGranted();

  Future<bool> request() async {
    final granted = await ref
        .read(notificationServiceProvider)
        .requestPermission();
    state = AsyncData(granted);
    return granted;
  }

  void recheck() => ref.invalidateSelf();
}

final notificationPermissionProvider =
    AsyncNotifierProvider<NotificationPermissionNotifier, bool>(
      NotificationPermissionNotifier.new,
    );

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// "Last updated" in Settings: the newest meal-of-the-day row, which the
/// background task writes. A small app-wide value, so a StreamProvider.
final latestDailyMealProvider = StreamProvider<DailyMeal?>(
  (ref) => ref.watch(mealRepositoryProvider).watchLatestDailyMeal(),
);
