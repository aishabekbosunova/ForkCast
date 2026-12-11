import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/error/app_failure.dart';
import 'package:forkcast/core/widgets/async_state_view.dart';

Widget _wrap(AsyncValue<List<int>> value, {VoidCallback? onRetry}) {
  return MaterialApp(
    home: Scaffold(
      body: AsyncStateView<List<int>>(
        value: value,
        isEmpty: (items) => items.isEmpty,
        empty: const Text('Nothing here'),
        onRetry: onRetry,
        data: (items) => Text('Items: ${items.length}'),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the four distinct states', (tester) async {
    await tester.pumpWidget(_wrap(const AsyncLoading()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(_wrap(const AsyncData([])));
    expect(find.text('Nothing here'), findsOneWidget);

    await tester.pumpWidget(_wrap(const AsyncData([1, 2])));
    expect(find.text('Items: 2'), findsOneWidget);

    var retried = 0;
    await tester.pumpWidget(
      _wrap(
        const AsyncError(NetworkFailure(), StackTrace.empty),
        onRetry: () => retried++,
      ),
    );
    expect(find.text('No connection'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, 1);
  });
}
