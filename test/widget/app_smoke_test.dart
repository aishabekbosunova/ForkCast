import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/app.dart';

void main() {
  testWidgets('App starts', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ForkcastApp()));
    expect(find.text('Forkcast'), findsWidgets);
  });
}
