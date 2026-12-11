import '../../domain/models/app_settings.dart';
import '../prefs/settings_storage.dart';

/// Typed access to the saved settings (documentation section 7.2).
class SettingsRepository {
  SettingsRepository(this._storage);

  final SettingsStorage _storage;

  static const themeModeKey = 'theme_mode';
  static const dailyMealEnabledKey = 'daily_meal_enabled';
  static const wifiOnlyKey = 'wifi_only';

  /// All settings at once; read in main() before the first frame, so the
  /// app starts in the saved theme without a flash.
  Future<AppSettings> load() async => AppSettings(
    themeMode: await themeMode(),
    dailyMealEnabled: await dailyMealEnabled(),
    wifiOnly: await wifiOnly(),
  );

  Future<AppThemeMode> themeMode() async =>
      AppThemeMode.parse(await _storage.getString(themeModeKey));

  Future<void> setThemeMode(AppThemeMode mode) =>
      _storage.setString(themeModeKey, mode.name);

  Future<bool> dailyMealEnabled() async =>
      await _storage.getBool(dailyMealEnabledKey) ?? false;

  Future<void> setDailyMealEnabled(bool value) =>
      _storage.setBool(dailyMealEnabledKey, value);

  Future<bool> wifiOnly() async => await _storage.getBool(wifiOnlyKey) ?? false;

  Future<void> setWifiOnly(bool value) => _storage.setBool(wifiOnlyKey, value);
}
