import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/meal_image.dart';
import '../../domain/models/favorite.dart';
import '../../domain/models/undo_action.dart';
import 'favorites_notifier.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritesNotifierProvider);
    final notifier = ref.read(favoritesNotifierProvider.notifier);
    final hasAny = state.favorites.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: Column(
        children: [
          if (hasAny)
            _FilterChips(
              selected: state.filter,
              onSelected: notifier.setFilter,
            ),
          Expanded(
            child: AsyncStateView<List<Favorite>>(
              value: state.visible,
              isEmpty: (list) => list.isEmpty,
              empty: hasAny
                  ? EmptyView(
                      icon: Icons.filter_list_off,
                      message: 'No meals with this status',
                      actionLabel: 'Show all',
                      onAction: () => notifier.setFilter(null),
                    )
                  : EmptyView(
                      icon: Icons.favorite_outline,
                      message: 'Meals you save will appear here',
                      actionLabel: 'Find a recipe',
                      onAction: () => context.go(Routes.home),
                    ),
              data: (favorites) => ListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: favorites.length,
                itemBuilder: (context, index) => _FavoriteTile(
                  favorite: favorites[index],
                  onRemove: notifier.remove,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final FavoritesFilter selected;
  final ValueChanged<FavoritesFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    const options = <(String, FavoritesFilter)>[
      ('All', null),
      ('Want to try', FavoriteStatus.wantToTry),
      ('Cooked', FavoriteStatus.cooked),
    ];
    // 56 dp high with 4 dp above and below: each chip keeps its full
    // 48 dp tap target.
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          for (final (label, value) in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(label),
                selected: selected == value,
                onSelected: (_) => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.favorite, required this.onRemove});

  final Favorite favorite;
  final Future<UndoAction> Function(String mealId) onRemove;

  Future<void> _remove(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final undo = await onRemove(favorite.meal.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${favorite.meal.name}'),
          action: SnackBarAction(label: 'Undo', onPressed: undo),
          // Undo is offered for the usual 4 seconds, then the bar closes.
          persist: false,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final meal = favorite.meal;
    return Dismissible(
      key: ValueKey('favorite-${meal.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: context.colors.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(
          Icons.delete_outline,
          color: context.colors.onErrorContainer,
          semanticLabel: 'Remove',
        ),
      ),
      onDismissed: (_) => _remove(context),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: MealImage(
            url: meal.previewUrl,
            width: 56,
            height: 56,
            semanticLabel: 'Photo of ${meal.name}',
          ),
        ),
        title: Text(meal.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: _Subtitle(favorite: favorite),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(Routes.meal(meal.id)),
      ),
    );
  }
}

class _Subtitle extends StatelessWidget {
  const _Subtitle({required this.favorite});

  final Favorite favorite;

  @override
  Widget build(BuildContext context) {
    final rating = favorite.rating;
    if (rating == null) return Text(favorite.status.label);
    return Semantics(
      label: '${favorite.status.label}, rating $rating of 5',
      excludeSemantics: true,
      child: Row(
        children: [
          Text(favorite.status.label),
          const SizedBox(width: 8),
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star : Icons.star_border,
              size: 16,
              color: context.colors.primary,
            ),
        ],
      ),
    );
  }
}
