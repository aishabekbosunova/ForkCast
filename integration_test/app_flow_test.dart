import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/app.dart';
import 'package:forkcast/data/db/app_database.dart';
import 'package:forkcast/di/providers.dart';
import 'package:integration_test/integration_test.dart';

import '../test/flows/shopping_flow.dart';

/// Integration test on a device or emulator: the real app with the real
/// TheMealDB API. Only the database is in memory, so the test leaves the
/// data saved on the device untouched.
///
/// Run with: flutter test integration_test
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('On a device: Home → category → recipe → "Add missing" → '
      'Shopping, then Back to Home', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ForkcastApp(),
      ),
    );

    final meal = await runShoppingFlow(tester);
    debugPrint('Opened and shopped for: $meal');
  });
}
