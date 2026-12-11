import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/ui/favorites/favorites_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

void main() {
  testWidgets('3. Favorites with no data show the empty state', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db: createTestDatabase(), api: FakeMealApi()),
        child: const MaterialApp(home: FavoritesScreen()),
      ),
    );
    await settle(tester);

    expect(find.text('Meals you save will appear here'), findsOneWidget);
    expect(find.text('Find a recipe'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    await disposeApp(tester);
  });
}
