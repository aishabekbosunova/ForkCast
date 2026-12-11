import 'package:shared_preferences/shared_preferences.dart';

/// Key-value settings. An interface, so tests use an in-memory fake.
abstract interface class SettingsStorage {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool value);
}

/// shared_preferences implementation.
///
/// [SharedPreferencesAsync] reads straight from storage with no in-memory
/// cache, so the background task (another isolate) never sees a stale value.
class SharedPrefsSettingsStorage implements SettingsStorage {
  SharedPrefsSettingsStorage([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<bool?> getBool(String key) => _prefs.getBool(key);

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);
}
