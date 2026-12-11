import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'app.dart';
import 'background/callback_dispatcher.dart';
import 'core/router/app_router.dart';
import 'data/repositories/settings_repository.dart';
import 'di/factories.dart';
import 'di/providers.dart';
import 'ui/settings/settings_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read before the first frame, so the saved theme applies at once.
  final settings = await SettingsRepository(createSettingsStorage()).load();
  await Workmanager().initialize(callbackDispatcher);

  // The container is created here, not inside a ProviderScope, so the
  // notification tap handler (outside the widget tree) can reach the router.
  final container = ProviderContainer(
    // Automatic retries are off: every screen shows its own error with a
    // Retry button instead (core requirement 9).
    retry: (_, _) => null,
    overrides: [initialSettingsProvider.overrideWithValue(settings)],
  );

  final notifications = container.read(notificationServiceProvider);
  final opener = NotificationOpener(() => container.read(routerProvider));
  // App running: a tap opens the recipe.
  await notifications.initialize(onTap: opener.open);
  // Cold start from a notification.
  final launchMealId = await notifications.launchMealId();

  runApp(
    UncontrolledProviderScope(container: container, child: const ForkcastApp()),
  );

  if (launchMealId != null) opener.open(launchMealId);
}
