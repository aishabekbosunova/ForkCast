import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_failure.dart';
import '../../core/state/offline_first.dart';
import '../../di/providers.dart';
import '../../domain/models/meal.dart';

/// Everything the recipe screen shows.
class MealDetailState {
  const MealDetailState({
    required this.meal,
    this.have = const {},
    this.isFavorite = false,
    this.hasReview = false,
  });

  final OfflineFirstState<Meal> meal;

  /// Names of the ingredients ticked "I have it". Kept here, not in the
  /// widget, so the ticks survive rotation.
  final Set<String> have;
  final bool isFavorite;
  final bool hasReview;

  MealDetailState copyWith({
    OfflineFirstState<Meal>? meal,
    Set<String>? have,
    bool? isFavorite,
    bool? hasReview,
  }) => MealDetailState(
    meal: meal ?? this.meal,
    have: have ?? this.have,
    isFavorite: isFavorite ?? this.isFavorite,
    hasReview: hasReview ?? this.hasReview,
  );
}

/// State holder of the recipe screen `/meal/:id`.
///
/// The recipe is shown from the database first. When only a summary is
/// stored (or nothing), it is completed with `lookup.php`. If that fails and
/// there is no full recipe in the database, the screen shows an error with
/// Retry.
class MealDetailNotifier extends Notifier<MealDetailState> {
  MealDetailNotifier(this.mealId);

  final String mealId;

  ({Meal? meal})? _cached;
  RefreshStatus _refresh = const RefreshDone();
  bool _refreshStarted = false;

  @override
  MealDetailState build() {
    final subscriptions = [
      ref.watch(mealRepositoryProvider).watchMeal(mealId).listen((meal) {
        _cached = (meal: meal);
        if (!_refreshStarted && (meal == null || !meal.hasDetails)) {
          _refreshStarted = true;
          unawaited(refresh());
          return;
        }
        _emit();
      }),
      ref
          .watch(favoritesRepositoryProvider)
          .watchState(mealId)
          .listen(
            (favorite) => state = state.copyWith(
              isFavorite: favorite.isFavorite,
              hasReview: favorite.hasReview,
            ),
          ),
    ];
    ref.onDispose(() {
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    return const MealDetailState(meal: OfflineFirstState.loading());
  }

  void _emit() {
    final combined = combineCacheAndRefresh(
      cached: _cached,
      isEmpty: (c) => c.meal == null || !c.meal!.hasDetails,
      refresh: _refresh,
    );
    final AsyncValue<Meal> view = switch (combined.view) {
      AsyncData(:final value) when value.meal?.hasDetails ?? false => AsyncData(
        value.meal!,
      ),
      AsyncData() => AsyncError(const NotFoundFailure(), StackTrace.current),
      AsyncError(:final error, :final stackTrace) => AsyncError(
        error,
        stackTrace,
      ),
      AsyncLoading() => const AsyncLoading(),
    };
    state = state.copyWith(
      meal: OfflineFirstState(view: view, showingCache: combined.showingCache),
    );
  }

  /// Loads the full recipe from the API (also the Retry button).
  Future<void> refresh() async {
    if (!ref.mounted) return;
    _refresh = const RefreshRunning();
    _emit();
    try {
      await ref.read(mealRepositoryProvider).refreshMeal(mealId);
      _refresh = const RefreshDone();
    } on AppFailure catch (failure) {
      _refresh = RefreshFailed(failure);
    }
    if (ref.mounted) _emit();
  }

  void toggleHave(String ingredientName) {
    final have = {...state.have};
    if (!have.remove(ingredientName)) have.add(ingredientName);
    state = state.copyWith(have: have);
  }

  Future<void> toggleFavorite() =>
      ref.read(favoritesRepositoryProvider).toggle(mealId);

  /// Adds the unticked ingredients to the shopping list; returns how many
  /// were added (0 when they are all there already).
  Future<int> addMissingToShoppingList() async {
    final meal = state.meal.view.value;
    if (meal == null) return 0;
    return ref
        .read(shoppingRepositoryProvider)
        .addMissing(meal, have: state.have);
  }
}

final mealDetailNotifierProvider = NotifierProvider.autoDispose
    .family<MealDetailNotifier, MealDetailState, String>(
      MealDetailNotifier.new,
    );
