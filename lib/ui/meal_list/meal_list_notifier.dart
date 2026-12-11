import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_failure.dart';
import '../../core/state/offline_first.dart';
import '../../di/providers.dart';
import '../../domain/models/meal.dart';

/// Which list: `type` is `category` or `area`.
typedef MealListArgs = ({String type, String value});

/// State holder of the "Meals of a category or cuisine" screen.
/// Offline-first: the list comes from drift; a refresh upserts from the API.
class MealListNotifier extends Notifier<OfflineFirstState<List<MealSummary>>> {
  MealListNotifier(this.args);

  final MealListArgs args;

  List<MealSummary>? _cached;
  RefreshStatus _refresh = const RefreshRunning();

  @override
  OfflineFirstState<List<MealSummary>> build() {
    final subscription = ref
        .watch(mealRepositoryProvider)
        .watchMealsOf(args.type, args.value)
        .listen((meals) {
          _cached = meals;
          _emit();
        });
    ref.onDispose(subscription.cancel);
    Future.microtask(refresh);
    return const OfflineFirstState.loading();
  }

  void _emit() {
    state = combineCacheAndRefresh(
      cached: _cached,
      isEmpty: (meals) => meals.isEmpty,
      refresh: _refresh,
    );
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    _refresh = const RefreshRunning();
    _emit();
    try {
      await ref
          .read(mealRepositoryProvider)
          .refreshMealsOf(args.type, args.value);
      _refresh = const RefreshDone();
    } on AppFailure catch (failure) {
      _refresh = RefreshFailed(failure);
    }
    if (ref.mounted) _emit();
  }
}

final mealListNotifierProvider = NotifierProvider.autoDispose
    .family<
      MealListNotifier,
      OfflineFirstState<List<MealSummary>>,
      MealListArgs
    >(MealListNotifier.new);
