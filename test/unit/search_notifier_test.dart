import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/data/repositories/meal_repository.dart';
import 'package:forkcast/di/providers.dart';
import 'package:forkcast/domain/models/meal.dart';
import 'package:forkcast/ui/search/search_notifier.dart';
import 'package:mocktail/mocktail.dart';

class MockMealRepository extends Mock implements MealRepository {}

const _chicken = Meal(id: '1', name: 'Chicken Handi');

void main() {
  late MockMealRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = MockMealRepository();
    container = ProviderContainer(
      overrides: [mealRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  SearchNotifier notifier() => container.read(searchNotifierProvider.notifier);
  SearchState state() => container.read(searchNotifierProvider);

  test('7. fast typing "c" -> "ch" -> "chi" sends a single request', () {
    when(() => repository.searchByName(any()))
        .thenAnswer((_) async => [_chicken]);

    fakeAsync((async) {
      notifier().setQuery('c');
      async.elapse(const Duration(milliseconds: 150));
      notifier().setQuery('ch');
      async.elapse(const Duration(milliseconds: 150));
      notifier().setQuery('chi');

      // Less than 400 ms of silence: nothing sent yet.
      async.elapse(const Duration(milliseconds: 399));
      verifyNever(() => repository.searchByName(any()));

      async.elapse(const Duration(milliseconds: 1));
      async.flushMicrotasks();

      verify(() => repository.searchByName('chi')).called(1);
      verifyNoMoreInteractions(repository);
      expect(state().results?.value, [_chicken]);
      expect(state().isSearching, isFalse);
    });
  });

  test('a slow answer to an outdated query is ignored', () {
    final slow = Completer<List<Meal>>();
    when(() => repository.searchByName('beef')).thenAnswer((_) => slow.future);
    when(() => repository.searchByName('chicken'))
        .thenAnswer((_) async => [_chicken]);

    fakeAsync((async) {
      notifier().setQuery('beef');
      async.elapse(searchDebounce);
      expect(state().isSearching, isTrue);

      notifier().setQuery('chicken');
      async.elapse(searchDebounce);
      async.flushMicrotasks();
      expect(state().results?.value, [_chicken]);

      // The old "beef" response arrives last and must not replace it.
      slow.complete(const [Meal(id: '2', name: 'Beef Wellington')]);
      async.flushMicrotasks();
      expect(state().results?.value, [_chicken]);
    });
  });

  test('clearing the field cancels the pending search and shows the hint', () {
    fakeAsync((async) {
      notifier().setQuery('chi');
      async.elapse(const Duration(milliseconds: 200));
      notifier().setQuery('');
      async.elapse(const Duration(seconds: 1));

      verifyNever(() => repository.searchByName(any()));
      expect(state().query, isEmpty);
      expect(state().results, isNull);
    });
  });
}
