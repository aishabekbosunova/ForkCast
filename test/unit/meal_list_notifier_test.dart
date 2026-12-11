import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/core/error/app_failure.dart';
import 'package:forkcast/core/state/offline_first.dart';
import 'package:forkcast/domain/models/meal.dart';
import 'package:forkcast/ui/meal_list/meal_list_notifier.dart';

import '../fakes/fake_meal_api.dart';
import '../fakes/test_app.dart';
import '../fakes/test_database.dart';

/// Listens until the notifier reaches a state that is not loading.
Future<OfflineFirstState<List<MealSummary>>> settled(
  ProviderContainer container,
  MealListArgs args,
) async {
  final provider = mealListNotifierProvider(args);
  container.listen(provider, (_, _) {});
  for (var i = 0; i < 50; i++) {
    final state = container.read(provider);
    if (state.view is! AsyncLoading) return state;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail('the notifier never settled');
}

void main() {
  test('9. empty database + failed refresh -> error; '
      'empty database + successful empty refresh -> empty', () async {
    final api = FakeMealApi()
      ..error = DioException(
        requestOptions: RequestOptions(path: 'filter.php'),
        type: DioExceptionType.connectionError,
      );
    final container = ProviderContainer(
      overrides: testOverrides(db: createTestDatabase(), api: api),
    );
    addTearDown(container.dispose);

    const args = (type: 'area', value: 'Atlantis');
    final failed = await settled(container, args);
    expect(failed.view, isA<AsyncError<List<MealSummary>>>());
    expect(failed.view.error, isA<NetworkFailure>());

    // Network back; TheMealDB knows no meals for this cuisine
    // ({"meals": null}). Now the screen shows the empty state, not an error.
    api.error = null;
    await container.read(mealListNotifierProvider(args).notifier).refresh();
    final data = container.read(mealListNotifierProvider(args));
    expect(data.view, isA<AsyncData<List<MealSummary>>>());
    expect(data.view.value, isEmpty);
    expect(data.showingCache, isFalse);
  });

  test('cached rows + failed refresh -> data, marked as cache', () {
    final state = combineCacheAndRefresh<List<int>>(
      cached: [1, 2],
      isEmpty: (v) => v.isEmpty,
      refresh: const RefreshFailed(NetworkFailure()),
    );
    expect(state.view.value, [1, 2]);
    expect(state.showingCache, isTrue);

    final empty = combineCacheAndRefresh<List<int>>(
      cached: [],
      isEmpty: (v) => v.isEmpty,
      refresh: const RefreshDone(),
    );
    expect(empty.view.value, isEmpty);
    expect(empty.showingCache, isFalse);
  });
}
