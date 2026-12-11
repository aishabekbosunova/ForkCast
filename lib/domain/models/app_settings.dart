/// The theme choice in Settings.
enum AppThemeMode {
  system('System'),
  light('Light'),
  dark('Dark');

  const AppThemeMode(this.label);

  final String label;

  static AppThemeMode parse(String? value) => AppThemeMode.values.firstWhere(
    (mode) => mode.name == value,
    orElse: () => AppThemeMode.system,
  );
}

/// Everything saved in Settings (documentation section 7.2).
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.dailyMealEnabled = false,
    this.wifiOnly = false,
  });

  final AppThemeMode themeMode;
  final bool dailyMealEnabled;
  final bool wifiOnly;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    bool? dailyMealEnabled,
    bool? wifiOnly,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    dailyMealEnabled: dailyMealEnabled ?? this.dailyMealEnabled,
    wifiOnly: wifiOnly ?? this.wifiOnly,
  );
}
