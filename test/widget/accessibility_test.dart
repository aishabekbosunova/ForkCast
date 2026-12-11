import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/theme/app_theme.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/ui/favorites/favorites_screen.dart';
import 'package:forkcast/ui/home/home_screen.dart';
import 'package:forkcast/ui/meal_detail/meal_detail_screen.dart';
import 'package:forkcast/ui/review/review_form_screen.dart';
import 'package:forkcast/ui/shopping/shopping_item_form_screen.dart';
import 'package:forkcast/ui/shopping/shopping_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

/// Flutter's accessibility checks on every main screen, light and dark:
/// tap targets of at least 48 x 48 dp, a label on everything tappable, and
/// enough contrast for text. Then each screen at Android's largest font
/// size (2x), where any overflow fails the test.
void main() {
  final screens = <String, Widget>{
    'Home': const HomeScreen(),
    'Recipe': const MealDetailScreen(mealId: '52772'),
    'Review form': const ReviewFormScreen(mealId: '52772'),
    'Favorites': const FavoritesScreen(),
    'Shopping': const ShoppingScreen(),
    'Shopping form': const ShoppingItemFormScreen(),
  };

  for (final dark in [false, true]) {
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      testWidgets('$name meets the accessibility guidelines '
          '(${dark ? 'dark' : 'light'})', (tester) async {
        usePhoneScreen(tester);
        final handle = tester.ensureSemantics();
        final container = ProviderContainer(
          overrides: testOverrides(
            db: createTestDatabase(),
            api: FakeMealApi(),
          ),
        );
        addTearDown(container.dispose);
        // Some data, so lists show real rows rather than empty states.
        await tester.runAsync(() async {
          final meal = await container
              .read(mealRepositoryProvider)
              .refreshMeal('52772');
          await container.read(favoritesRepositoryProvider).add('52772');
          await container
              .read(shoppingRepositoryProvider)
              .addMissing(meal, have: {});
        });

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: screen,
            ),
          ),
        );
        await settle(tester);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
        await disposeApp(tester);
      });
    }
  }

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name fits at 2x font size', (tester) async {
      usePhoneScreen(tester);
      final container = ProviderContainer(
        overrides: testOverrides(db: createTestDatabase(), api: FakeMealApi()),
      );
      addTearDown(container.dispose);
      await tester.runAsync(() async {
        final meal = await container
            .read(mealRepositoryProvider)
            .refreshMeal('52772');
        await container.read(favoritesRepositoryProvider).add('52772');
        await container
            .read(shoppingRepositoryProvider)
            .addMissing(meal, have: {});
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: screen,
          ),
        ),
      );
      await settle(tester);

      // A RenderFlex overflow is reported as an exception.
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    });
  }
}
