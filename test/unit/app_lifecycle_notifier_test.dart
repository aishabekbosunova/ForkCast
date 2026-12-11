import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/state/offline_first.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/ui/home/home_notifier.dart';
import 'package:forkcast/ui/settings/settings_notifier.dart';
import 'package:forkcast/ui/shell/app_lifecycle_notifier.dart';

import '../fakes/fake_background.dart';

/// Counts refreshes instead of loading anything.
class CountingHomeNotifier extends HomeNotifier {
  int refreshes = 0;

  @override
  OfflineFirstState<HomeData> build() => const OfflineFirstState.loading();

  @override
  Future<void> refresh({bool includeDailyMeal = true}) async => refreshes++;
}

void main() {
  late DateTime now;
  late CountingHomeNotifier home;
  late FakeNotificationService notifications;
  late ProviderContainer container;

  setUp(() {
    now = DateTime(2026, 12, 12, 14);
    home = CountingHomeNotifier();
    notifications = FakeNotificationService();
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        homeNotifierProvider.overrideWith(() => home),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);
  });

  AppLifecycleNotifier lifecycle() =>
      container.read(appLifecycleProvider.notifier);

  test('11. resuming after 31 minutes refreshes Home, '
      'after 5 minutes it does not', () async {
    lifecycle().onPaused();
    now = now.add(const Duration(minutes: 5));
    await lifecycle().onResumed();
    expect(home.refreshes, 0);

    lifecycle().onPaused();
    now = now.add(const Duration(minutes: 31));
    await lifecycle().onResumed();
    expect(home.refreshes, 1);
  });

  test('a new date refreshes even after a short pause', () async {
    now = DateTime(2026, 12, 12, 23, 55);
    lifecycle().onPaused();
    now = DateTime(2026, 12, 13, 0, 5);
    await lifecycle().onResumed();
    expect(home.refreshes, 1);
  });

  test('resuming re-checks the notification permission', () async {
    container.listen(notificationPermissionProvider, (_, _) {});
    await container.read(notificationPermissionProvider.future);
    final before = notifications.permissionChecks;

    lifecycle().onPaused();
    await lifecycle().onResumed();
    await container.read(notificationPermissionProvider.future);
    expect(notifications.permissionChecks, before + 1);
  });
}
