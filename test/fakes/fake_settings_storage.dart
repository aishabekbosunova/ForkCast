import 'package:forkcast/data/prefs/settings_storage.dart';

/// In-memory SettingsStorage; [values] plays the role of the device storage.
class FakeSettingsStorage implements SettingsStorage {
  final values = <String, Object>{};

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<void> setString(String key, String value) async => values[key] = value;

  @override
  Future<bool?> getBool(String key) async => values[key] as bool?;

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;
}
