import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/domain/models/favorite.dart';
import 'package:forkcast/ui/review/review_form_notifier.dart';
import 'package:forkcast/ui/review/review_form_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

void main() {
  testWidgets('4. Review form: Save is disabled without a rating; '
      'the note is limited to 500 characters', (tester) async {
    usePhoneScreen(tester);
    final container = ProviderContainer(
      overrides: testOverrides(db: createTestDatabase(), api: FakeMealApi()),
    );
    addTearDown(container.dispose);
    // The recipe is in the database, as when the form is opened from it.
    await tester.runAsync(
      () => container.read(mealRepositoryProvider).refreshMeal('52772'),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: openerApp(const ReviewFormScreen(mealId: '52772')),
      ),
    );
    await tester.tap(find.text('Open'));
    await settle(tester);

    expect(find.text('Teriyaki Chicken Casserole'), findsOneWidget);
    FilledButton saveButton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save review'),
    );
    expect(saveButton().onPressed, isNull);
    expect(find.text('Tap a star to rate'), findsOneWidget);

    // Typing past the limit stops at 500 characters...
    await tester.enterText(find.byType(TextFormField), 'a' * 501);
    await tester.pump();
    expect(find.text('500/500'), findsOneWidget);
    // ...and the validator rejects a longer note anyway.
    expect(validateReviewNote('a' * 501), 'At most 500 characters');
    expect(validateReviewNote('a' * 500), isNull);

    // A rating enables Save; saving stores the review and closes the form.
    await tester.tap(find.byTooltip('Rate 4 of 5'));
    await tester.pump();
    expect(saveButton().onPressed, isNotNull);
    await tester.tap(find.text('Save review'));
    await settle(tester);

    expect(find.text('Open'), findsOneWidget);
    final review = await tester.runAsync<Review?>(
      () => container.read(favoritesRepositoryProvider).getReview('52772'),
    );
    expect(review?.rating, 4);
    expect(review?.note, hasLength(500));
    await disposeApp(tester);
  });
}
