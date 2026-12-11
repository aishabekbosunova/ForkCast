import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/ui/home/home_screen.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

Widget _home(FakeMealApi api) => ProviderScope(
  overrides: testOverrides(db: createTestDatabase(), api: api),
  child: const MaterialApp(home: HomeScreen()),
);

void main() {
  testWidgets('1. Home shows a loading indicator, then categories', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.runAsync(() async {
      await tester.pumpWidget(_home(FakeMealApi()));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Let the fake API answer and the database stream emit.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();

    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Beef'), findsOneWidget);
    expect(find.text('World cuisines'), findsOneWidget);
    // The meal-of-the-day card starts once Home shows data, then fills
    // itself from random.php.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.text('Meal of the day'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('2. With no cache and no network: error with Retry, '
      'and Retry reloads', (tester) async {
    usePhoneScreen(tester);
    final api = FakeMealApi()
      ..error = DioException(
        requestOptions: RequestOptions(path: 'categories.php'),
        type: DioExceptionType.connectionError,
      );
    await tester.runAsync(() async {
      await tester.pumpWidget(_home(api));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();

    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    // The network is back; Retry loads the data.
    api.error = null;
    await tester.tap(find.text('Retry'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();

    expect(find.text('Beef'), findsOneWidget);
    expect(api.calls.where((c) => c == 'categories'), hasLength(2));
    await disposeApp(tester);
  });
}
