import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/data/repositories/settings_repository.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/domain/models/app_settings.dart';
import 'package:forkcast/ui/settings/settings_notifier.dart';

import '../fakes/fake_background.dart';
import '../fakes/fake_settings_storage.dart';

void main() {
  test('8. SettingsNotifier saves the theme and it is read back '
      'after a restart', () async {
    final storage = FakeSettingsStorage();

    // First run: default theme, the user picks Dark.
    final firstRun = ProviderContainer(
      overrides: [settingsStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(firstRun.dispose);
    expect(
      firstRun.read(settingsNotifierProvider).themeMode,
      AppThemeMode.system,
    );
    await firstRun
        .read(settingsNotifierProvider.notifier)
        .setThemeMode(AppThemeMode.dark);
    expect(
      firstRun.read(settingsNotifierProvider).themeMode,
      AppThemeMode.dark,
    );
    expect(storage.values[SettingsRepository.themeModeKey], 'dark');

    // "Restart": main() loads the settings from the same storage.
    final loaded = await SettingsRepository(storage).load();
    final secondRun = ProviderContainer(
      overrides: [
        settingsStorageProvider.overrideWithValue(storage),
        initialSettingsProvider.overrideWithValue(loaded),
      ],
    );
    addTearDown(secondRun.dispose);
    expect(
      secondRun.read(settingsNotifierProvider).themeMode,
      AppThemeMode.dark,
    );
  });

  test('an unknown saved value falls back to System', () async {
    final storage = FakeSettingsStorage()
      ..values[SettingsRepository.themeModeKey] = 'purple';
    expect(
      (await SettingsRepository(storage).load()).themeMode,
      AppThemeMode.system,
    );
  });

  group('meal of the day switch', () {
    late FakeBackgroundScheduler scheduler;
    late FakeNotificationService notifications;
    late FakeSettingsStorage storage;
    late ProviderContainer container;

    setUp(() {
      scheduler = FakeBackgroundScheduler();
      notifications = FakeNotificationService(granted: false);
      storage = FakeSettingsStorage();
      container = ProviderContainer(
        overrides: [
          settingsStorageProvider.overrideWithValue(storage),
          backgroundSchedulerProvider.overrideWithValue(scheduler),
          notificationServiceProvider.overrideWithValue(notifications),
        ],
      );
      addTearDown(container.dispose);
    });

    SettingsNotifier notifier() =>
        container.read(settingsNotifierProvider.notifier);

    test('on: asks for permission and schedules even if declined; '
        'Wi-Fi re-registers; off cancels', () async {
      await notifier().setDailyMealEnabled(true);
      expect(scheduler.calls, ['schedule(wifiOnly: false)']);
      expect(container.read(notificationPermissionProvider).value, isFalse);
      expect(storage.values[SettingsRepository.dailyMealEnabledKey], isTrue);

      await notifier().setWifiOnly(true);
      expect(scheduler.calls.last, 'reschedule(wifiOnly: true)');

      await notifier().setDailyMealEnabled(false);
      expect(scheduler.calls.last, 'cancel');
    });

    test('Wi-Fi only while the task is off only saves the choice', () async {
      await notifier().setWifiOnly(true);
      expect(scheduler.calls, isEmpty);
      expect(storage.values[SettingsRepository.wifiOnlyKey], isTrue);
    });
  });
}
