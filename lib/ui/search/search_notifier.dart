import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/models/meal.dart';

enum SearchMode { byName, byIngredient }

/// The request goes out this long after the last keystroke.
const searchDebounce = Duration(milliseconds: 400);

class SearchState {
  const SearchState({
    this.mode = SearchMode.byName,
    this.query = '',
    this.results,
    this.isSearching = false,
    this.ingredients,
    this.ingredientFilter = '',
    this.selectedIngredient,
  });

  final SearchMode mode;

  /// The text in the name field, trimmed.
  final String query;

  /// The last finished search (by name, or by the selected ingredient).
  /// Null before the first search: the screen shows a hint.
  final AsyncValue<List<MealSummary>>? results;

  /// A request is running. The old [results] stay on screen under a thin
  /// progress bar meanwhile.
  final bool isSearching;

  /// All ingredients for the "By ingredient" mode, loaded once.
  final AsyncValue<List<IngredientOption>>? ingredients;
  final String ingredientFilter;
  final String? selectedIngredient;

  List<IngredientOption> get filteredIngredients {
    final all = ingredients?.value ?? const [];
    final filter = ingredientFilter.trim().toLowerCase();
    if (filter.isEmpty) return all;
    return [
      for (final i in all)
        if (i.name.toLowerCase().contains(filter)) i,
    ];
  }

  SearchState copyWith({
    SearchMode? mode,
    String? query,
    AsyncValue<List<MealSummary>>? Function()? results,
    bool? isSearching,
    AsyncValue<List<IngredientOption>>? ingredients,
    String? ingredientFilter,
    String? Function()? selectedIngredient,
  }) => SearchState(
    mode: mode ?? this.mode,
    query: query ?? this.query,
    results: results != null ? results() : this.results,
    isSearching: isSearching ?? this.isSearching,
    ingredients: ingredients ?? this.ingredients,
    ingredientFilter: ingredientFilter ?? this.ingredientFilter,
    selectedIngredient: selectedIngredient != null
        ? selectedIngredient()
        : this.selectedIngredient,
  );
}

/// State holder of the Search tab. Search is online-only by design
/// (documentation section 4.3); results are still stored by the repository,
/// so a recipe opened from them works offline later.
class SearchNotifier extends Notifier<SearchState> {
  Timer? _debounce;

  /// Increases with every request; a response whose number is no longer the
  /// latest is from an outdated query and is ignored.
  int _generation = 0;

  @override
  SearchState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const SearchState();
  }

  void setMode(SearchMode mode) {
    if (mode == state.mode) return;
    _debounce?.cancel();
    _generation++;
    state = SearchState(
      mode: mode,
      query: state.query,
      ingredients: state.ingredients,
      ingredientFilter: state.ingredientFilter,
    );
    if (mode == SearchMode.byName && state.query.isNotEmpty) {
      unawaited(_searchByName(state.query));
    }
    if (mode == SearchMode.byIngredient &&
        state.ingredients is! AsyncData<List<IngredientOption>>) {
      unawaited(loadIngredients());
    }
  }

  /// Called on every keystroke; the request waits for [searchDebounce] of
  /// silence.
  void setQuery(String text) {
    final query = text.trim();
    if (query == state.query) return;
    _debounce?.cancel();
    if (query.isEmpty) {
      _generation++;
      state = state.copyWith(
        query: '',
        results: () => null,
        isSearching: false,
      );
      return;
    }
    state = state.copyWith(query: query);
    _debounce = Timer(searchDebounce, () => _searchByName(query));
  }

  /// Retry after an error, without waiting for the debounce.
  Future<void> retry() async {
    switch (state.mode) {
      case SearchMode.byName when state.query.isNotEmpty:
        await _searchByName(state.query);
      case SearchMode.byIngredient:
        final ingredient = state.selectedIngredient;
        if (ingredient != null) {
          await selectIngredient(ingredient);
        } else {
          await loadIngredients();
        }
      case SearchMode.byName:
        break;
    }
  }

  Future<void> _searchByName(String query) =>
      _run(() => ref.read(mealRepositoryProvider).searchByName(query));

  Future<void> _run(Future<List<MealSummary>> Function() request) async {
    final generation = ++_generation;
    state = state.copyWith(isSearching: true);
    AsyncValue<List<MealSummary>> result;
    try {
      result = AsyncData(await request());
    } on Object catch (error, stack) {
      result = AsyncError(error, stack);
    }
    if (!ref.mounted || generation != _generation) return;
    state = state.copyWith(results: () => result, isSearching: false);
  }

  // --- By ingredient ------------------------------------------------------

  Future<void> loadIngredients() async {
    state = state.copyWith(ingredients: const AsyncLoading());
    AsyncValue<List<IngredientOption>> result;
    try {
      result = AsyncData(await ref.read(mealRepositoryProvider).ingredients());
    } on Object catch (error, stack) {
      result = AsyncError(error, stack);
    }
    if (ref.mounted) state = state.copyWith(ingredients: result);
  }

  void setIngredientFilter(String text) =>
      state = state.copyWith(ingredientFilter: text);

  Future<void> selectIngredient(String ingredient) {
    state = state.copyWith(
      selectedIngredient: () => ingredient,
      results: state.selectedIngredient == ingredient ? null : () => null,
    );
    return _run(
      () => ref.read(mealRepositoryProvider).searchByIngredient(ingredient),
    );
  }

  /// Back from the meals of an ingredient to the ingredient list.
  void clearIngredient() {
    _generation++;
    state = state.copyWith(
      selectedIngredient: () => null,
      results: () => null,
      isSearching: false,
    );
  }
}

final searchNotifierProvider = NotifierProvider<SearchNotifier, SearchState>(
  SearchNotifier.new,
);
