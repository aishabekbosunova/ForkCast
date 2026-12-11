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
}

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// "Last updated" in Settings: the newest meal-of-the-day row, which the
/// background task writes. A small app-wide value, so a StreamProvider.
final latestDailyMealProvider = StreamProvider<DailyMeal?>(
  (ref) => ref.watch(mealRepositoryProvider).watchLatestDailyMeal(),
);
