import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/app.dart';
import 'package:forkcast/core/router/app_router.dart';
import 'package:forkcast/core/widgets/meal_card.dart';
import 'package:forkcast/ui/meal_detail/meal_detail_screen.dart';
import 'package:forkcast/ui/review/review_form_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/full_app.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';
import '../flows/shopping_flow.dart';

/// A Pixel 7 turned to landscape: 915 x 412 dp, wider than 600 dp.
void _useLandscape(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(2400, 1080)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

const _meal = 'Teriyaki Chicken Casserole';

final _pane = find.byWidgetPredicate(
  (w) => w is MealDetailScreen && w.embedded,
);

final _paneScrollable = find.descendant(
  of: _pane,
  matching: find.byType(Scrollable),
);

void main() {
  testWidgets('Adaptive layout: on a wide screen the meal list and the '
      'recipe are side by side; in portrait a tap opens the recipe screen', (
    tester,
  ) async {
    _useLandscape(tester);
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
    container.read(routerProvider).go(Routes.mealList('category', 'Chicken'));

    // Wide: the grid on the left, a hint on the right until a meal is chosen.
    await pumpUntilFound(tester, find.byType(MealCard));
    expect(find.text('Choose a meal to see its recipe'), findsOneWidget);

    final card = find.widgetWithText(MealCard, _meal);
    await _scrollGridTo(tester, card);
    await tester.tap(card);
    await _waitForRecipeInPane(tester);

    // The recipe opened in the pane, next to the list, not as a new screen.
    expect(_pane, findsOneWidget);
    expect(find.byType(MealCard), findsWidgets);
    expect(tester.widget<MealCard>(card).selected, isTrue);
    expect(
      find.descendant(of: _pane, matching: find.byType(BackButton)),
      findsNothing,
    );

    // Wide layout meets the accessibility guidelines too.
    final semantics = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();

    // A screen opened from the pane (the review form) works and closes back
    // to the side-by-side view; the pane's heroes do not clash with the
    // grid's.
    final review = find.descendant(
      of: _pane,
      matching: find.text('Leave a review'),
    );
    await tester.scrollUntilVisible(review, 150, scrollable: _paneScrollable);
    await tester.ensureVisible(review);
    await tester.pump();
    await tester.tap(review);
    await pumpUntilFound(tester, find.byType(ReviewFormScreen));
    await tester.binding.handlePopRoute();
    await pumpUntilFound(tester, _pane);
    expect(find.byType(ReviewFormScreen), findsNothing);

    // Rotated to portrait (narrow): only the grid; the choice is kept.
    usePhoneScreen(tester);
    await tester.pump();
    expect(_pane, findsNothing);
    expect(find.byType(MealCard), findsWidgets);

    // In portrait a tap opens the full recipe screen with a Back button.
    await _scrollGridTo(tester, card);
    await tester.tap(card);
    await pumpUntilFound(
      tester,
      find.byWidgetPredicate((w) => w is MealDetailScreen && !w.embedded),
    );
    expect(find.byType(BackButton), findsOneWidget);
    await tester.binding.handlePopRoute();
    await pumpUntilFound(tester, find.byType(MealCard));

    // Back to landscape: the same meal is still open beside the list.
    _useLandscape(tester);
    await tester.pump();
    await _waitForRecipeInPane(tester);
    expect(_pane, findsOneWidget);
    await disposeApp(tester);
  });
}

/// Waits until the pane shows the full recipe: its name, then (scrolled into
/// view) "Ingredients (9)" once lookup.php has filled in the ingredients.
Future<void> _waitForRecipeInPane(WidgetTester tester) async {
  await pumpUntilFound(
    tester,
    find.descendant(of: _pane, matching: find.text(_meal)),
  );
  await tester.scrollUntilVisible(
    find.descendant(of: _pane, matching: find.textContaining('Ingredients (')),
    100,
    scrollable: _paneScrollable,
  );
  await pumpUntilFound(tester, find.text('Ingredients (9)'));
}

/// Scrolls the meal grid from the top down to [card] and fully into view.
Future<void> _scrollGridTo(WidgetTester tester, Finder card) async {
  final grid = find.byType(Scrollable).first;
  tester.state<ScrollableState>(grid).position.jumpTo(0);
  await tester.pump();
  await tester.scrollUntilVisible(card, 400, scrollable: grid);
  await tester.ensureVisible(card);
  await tester.pump();
}
