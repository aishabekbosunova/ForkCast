import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/router/app_router.dart';
import 'package:go_router/go_router.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the same tap reported twice on a cold start opens once', () {
    var now = DateTime(2026, 12, 12, 9);
    final opener = NotificationOpener(
      () => GoRouter(routes: const []),
      clock: () => now,
    );

    expect(opener.open('52772'), isTrue); // tap callback
    expect(opener.open('52772'), isFalse); // launch details, same tap
    expect(opener.open('52959'), isTrue); // another meal

    now = now.add(const Duration(minutes: 1));
    expect(opener.open('52959'), isTrue); // a later, real second tap
  });
}
