import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/app.dart';
import 'package:forkcast/di/providers.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/full_app.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';
import '../flows/shopping_flow.dart';

/// Navigation test through the whole app: the real router, tabs and
/// screens, on the fixture API and an in-memory database. The same flow
/// runs on a device in integration_test/app_flow_test.dart.
void main() {
  testWidgets('Navigation: Home → category → recipe → "Add missing" → '
      'Shopping, then Back to Home', (tester) async {
    usePhoneScreen(tester);
    final container = ProviderContainer(
      overrides: fullAppOverrides(db: createTestDatabase(), api: FakeMealApi()),
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ForkcastApp(),
      ),
    );

    await runShoppingFlow(tester, mealName: 'Teriyaki Chicken Casserole');

    // The items really are in the database: 9 ingredients, 1 ticked.
    final unbought = await tester.runAsync(
      () => container
          .read(shoppingRepositoryProvider)
          .watchUncheckedCount()
          .first,
    );
    expect(unbought, 8);
    await disposeApp(tester);
  });
}
