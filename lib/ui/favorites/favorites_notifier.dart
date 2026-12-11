import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/undo_action.dart';
import '../../di/providers.dart';
import '../../domain/models/favorite.dart';

/// Filter chips of the Favorites tab; null means "All".
typedef FavoritesFilter = FavoriteStatus?;

class FavoritesState {
  const FavoritesState({required this.favorites, this.filter});

  final AsyncValue<List<Favorite>> favorites;
  final FavoritesFilter filter;

  /// The favorites that pass the selected chip.
  AsyncValue<List<Favorite>> get visible => favorites.whenData(
    (all) => filter == null
        ? all
        : [
            for (final f in all)
              if (f.status == filter) f,
          ],
  );

  FavoritesState copyWith({
    AsyncValue<List<Favorite>>? favorites,
    FavoritesFilter Function()? filter,
  }) => FavoritesState(
    favorites: favorites ?? this.favorites,
    filter: filter != null ? filter() : this.filter,
  );
}

/// Holds the selected filter and the favorites stream. Adding a favorite on
/// the recipe screen shows up here at once, because drift's watch() emits.
class FavoritesNotifier extends Notifier<FavoritesState> {
  @override
  FavoritesState build() {
    final subscription = ref
        .watch(favoritesRepositoryProvider)
        .watchFavorites()
        .listen(
          (favorites) =>
              state = state.copyWith(favorites: AsyncData(favorites)),
          onError: (Object error, StackTrace stack) =>
              state = state.copyWith(favorites: AsyncError(error, stack)),
        );
    ref.onDispose(subscription.cancel);
    return const FavoritesState(favorites: AsyncLoading());
  }

  void setFilter(FavoritesFilter filter) =>
      state = state.copyWith(filter: () => filter);

  Future<UndoAction> remove(String mealId) =>
      ref.read(favoritesRepositoryProvider).remove(mealId);
}

final favoritesNotifierProvider =
    NotifierProvider<FavoritesNotifier, FavoritesState>(FavoritesNotifier.new);
