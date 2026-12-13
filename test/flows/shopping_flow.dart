import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/widgets/meal_card.dart';

/// Pumps frames until [finder] finds a widget. Works both in widget tests
/// (fake API, fake time) and on a device (real API, real time): real waits
/// and frames alternate until the data arrives or [timeout] passes.
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Timed out waiting for $finder');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Let a route transition or a Hero flight that is still running finish.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The scrollable of the screen on top (screens under it are offstage).
Finder get _screenScrollable => find.byType(Scrollable).first;

/// The number in brackets at the end of a text such as "Ingredients (9)".
int _countIn(WidgetTester tester, Finder text) {
  final data = tester.widget<Text>(text).data!;
  return int.parse(RegExp(r'\((\d+)\)$').firstMatch(data)!.group(1)!);
}

/// The core flow of the app, through four screens and back:
///
/// Home → "Chicken" category → recipe → tick an ingredient → "Add missing to
/// shopping list" → SnackBar "Open" → Shopping tab, where the recipe's
/// group and the tab badge show the added items. Then the system Back button
/// goes from Shopping to the Home tab (which kept the meal list) and from
/// the meal list back to Home.
///
/// [mealName] picks the card to open; without it the first card is opened.
/// Returns the name of the opened meal.
Future<String> runShoppingFlow(WidgetTester tester, {String? mealName}) async {
  // Screen 1: Home.
  await pumpUntilFound(tester, find.text('Categories'));
  final chicken = find.widgetWithText(InkWell, 'Chicken').last;
  await tester.scrollUntilVisible(chicken, 300, scrollable: _screenScrollable);
  await _bringIntoView(tester, chicken);
  await tester.tap(chicken);

  // Screen 2: meals of the category.
  await pumpUntilFound(tester, find.byType(MealCard));
  expect(find.widgetWithText(AppBar, 'Chicken'), findsOneWidget);
  final card = mealName == null
      ? find.byType(MealCard).first
      : find.widgetWithText(MealCard, mealName);
  await tester.scrollUntilVisible(card, 400, scrollable: _screenScrollable);
  await _bringIntoView(tester, card);
  final name = tester.widget<MealCard>(card).meal.name;
  await tester.tap(card);

  // Screen 3: the recipe.
  final ingredientsTitle = find.textContaining('Ingredients (');
  await pumpUntilFound(tester, ingredientsTitle);
  expect(find.text(name), findsWidgets);
  final total = _countIn(tester, ingredientsTitle);
  final firstIngredient = find.byType(CheckboxListTile).first;
  await _bringIntoView(tester, firstIngredient);
  await tester.tap(firstIngredient);
  await tester.pump();

  final addMissing = find.textContaining('Add missing to shopping list (');
  await tester.scrollUntilVisible(
    addMissing,
    300,
    scrollable: _screenScrollable,
  );
  await _bringIntoView(tester, addMissing);
  final missing = _countIn(tester, addMissing);
  expect(missing, total - 1, reason: 'one ingredient is ticked as owned');
  await tester.tap(addMissing);
  await pumpUntilFound(
    tester,
    find.text('Added $missing ${missing == 1 ? 'item' : 'items'}'),
  );
  await tester.tap(find.text('Open'));

  // Screen 4: Shopping. The badge and the recipe's group follow the database.
  await pumpUntilFound(tester, find.byTooltip('Shopping, $missing to buy'));
  expect(find.text(name), findsOneWidget, reason: 'group header');
  expect(find.text('Your shopping list is empty'), findsNothing);

  // System Back at the root of the Shopping tab switches to Home, whose tab
  // kept its stack: the meal list is still open.
  await tester.binding.handlePopRoute();
  await pumpUntilFound(tester, find.widgetWithText(AppBar, 'Chicken'));
  // Back once more closes the meal list.
  await tester.binding.handlePopRoute();
  await pumpUntilFound(tester, find.widgetWithText(AppBar, 'Forkcast'));
  expect(find.widgetWithText(AppBar, 'Chicken'), findsNothing);
  return name;
}

/// Scrolls [finder] to the top of its list, so it is not hidden under the
/// bottom bar, and lets the scroll settle.
Future<void> _bringIntoView(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 100));
}
