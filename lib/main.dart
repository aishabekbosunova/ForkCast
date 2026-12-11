import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'app.dart';
import 'background/callback_dispatcher.dart';
import 'data/repositories/settings_repository.dart';
import 'di/factories.dart';
import 'ui/settings/settings_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read before the first frame, so the saved theme applies at once.
  final settings = await SettingsRepository(createSettingsStorage()).load();
  await Workmanager().initialize(callbackDispatcher);
  runApp(
    ProviderScope(
      // Automatic retries are off: every screen shows its own error with a
      // Retry button instead (core requirement 9).
      retry: (_, _) => null,
      overrides: [initialSettingsProvider.overrideWithValue(settings)],
      child: const ForkcastApp(),
    ),
  );
}
