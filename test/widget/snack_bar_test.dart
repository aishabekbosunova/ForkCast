import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/extensions/context_extensions.dart';

void main() {
  testWidgets('a SnackBar with an action closes by itself', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => context.showSnack(
                'Added 3 items',
                action: SnackBarAction(label: 'Open', onPressed: () {}),
              ),
              child: const Text('Add'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Added 3 items'), findsOneWidget);

    // The default display time is 4 seconds.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Added 3 items'), findsNothing);
  });
}
