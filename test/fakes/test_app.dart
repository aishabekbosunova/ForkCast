import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:forkcast/core/widgets/meal_image.dart';
import 'package:forkcast/data/db/app_database.dart';
import 'package:forkcast/di/providers.dart';

import 'fake_meal_api.dart';
import 'test_database.dart';

/// Overrides that make the real app run on fakes: in-memory database, fixture
/// API, fixed clock, no network images.
List<Override> testOverrides({
  required AppDatabase db,
  required FakeMealApi api,
}) => [
  databaseProvider.overrideWithValue(db),
  mealApiProvider.overrideWithValue(api),
  clockProvider.overrideWithValue(fixedNow),
  networkImagesEnabledProvider.overrideWithValue(false),
];

/// Unmounts the app so Riverpod disposes the providers, then lets drift's
/// zero-duration stream-cleanup timers run before the test ends.
Future<void> disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}

/// A Pixel 7-sized screen (412 x 915 dp) instead of the default 800 x 600.
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}
