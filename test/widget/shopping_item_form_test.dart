import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/ui/shopping/shopping_item_form_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

void main() {
  testWidgets('5. Shopping form: an empty name is not saved, '
      'a filled one is', (tester) async {
    usePhoneScreen(tester);
    final container = ProviderContainer(
      overrides: testOverrides(db: createTestDatabase(), api: FakeMealApi()),
    );
    addTearDown(container.dispose);
    Future<int> itemCount() async => (await tester.runAsync(
      () => container.read(shoppingRepositoryProvider).watchItems().first,
    ))!.length;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: openerApp(const ShoppingItemFormScreen()),
      ),
    );
    await tester.tap(find.text('Open'));
    await settle(tester);

    // Empty name: an error, nothing saved, the form stays open.
    await tester.tap(find.text('Add item'));
    await tester.pump();
    expect(find.text('Enter a name'), findsOneWidget);
    expect(await itemCount(), 0);
    expect(find.text('New item'), findsOneWidget);

    // Filled in: saved, and the form closes.
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Milk');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantity (optional)'),
      '1 l',
    );
    await tester.tap(find.text('Add item'));
    await settle(tester);

    expect(find.text('Open'), findsOneWidget);
    final items = await tester.runAsync(
      () => container.read(shoppingRepositoryProvider).watchItems().first,
    );
    expect(items!.single.name, 'Milk');
    expect(items.single.measure, '1 l');
    await disposeApp(tester);
  });
}
