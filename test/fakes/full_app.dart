import 'package:flutter_riverpod/misc.dart';
import 'package:forkcast/data/db/app_database.dart';
import 'package:forkcast/di/providers.dart';

import 'fake_background.dart';
import 'fake_meal_api.dart';
import 'fake_settings_storage.dart';
import 'test_app.dart';

/// Overrides for running the whole app ([ForkcastApp] with its router) on
/// fakes: besides the data sources, the platform services are fakes too.
List<Override> fullAppOverrides({
  required AppDatabase db,
  required FakeMealApi api,
}) => [
  ...testOverrides(db: db, api: api),
  settingsStorageProvider.overrideWithValue(FakeSettingsStorage()),
  notificationServiceProvider.overrideWithValue(FakeNotificationService()),
  backgroundSchedulerProvider.overrideWithValue(FakeBackgroundScheduler()),
];
