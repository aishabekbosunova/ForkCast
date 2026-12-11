import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/ui/meal_detail/meal_detail_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

void main() {
  testWidgets('Recipe: loads from the API; the heart adds it to favorites '
      'and its label changes', (tester) async {
    usePhoneScreen(tester);
    final container = ProviderContainer(
      overrides: testOverrides(db: createTestDatabase(), api: FakeMealApi()),
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MealDetailScreen(mealId: '52772')),
      ),
    );
    await settle(tester);

    expect(find.text('Teriyaki Chicken Casserole'), findsWidgets);
    expect(find.text('Ingredients (9)'), findsOneWidget);

    await tester.tap(find.byTooltip('Add to favorites'));
    await settle(tester);

    expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    final isFavorite = await tester.runAsync(
      () => container
          .read(favoritesRepositoryProvider)
          .watchIsFavorite('52772')
          .first,
    );
    expect(isFavorite, isTrue);
    await disposeApp(tester);
  });
}
