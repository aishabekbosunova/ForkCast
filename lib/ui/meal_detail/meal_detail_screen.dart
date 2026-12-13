import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/meal_card.dart';
import '../../core/widgets/meal_image.dart';
import '../../domain/models/meal.dart';
import 'favorite_button.dart';
import 'meal_detail_notifier.dart';

/// The recipe: `/meal/:id`.
///
/// With [embedded] it is the right-hand pane of a wide meal list (list and
/// recipe side by side): there is no Back button, because the list stays on
/// screen, and the photo header is lower.
class MealDetailScreen extends ConsumerWidget {
  const MealDetailScreen({
    super.key,
    required this.mealId,
    this.embedded = false,
  });

  final String mealId;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = mealDetailNotifierProvider(mealId);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    return Scaffold(
      body: AsyncStateView<Meal>(
        value: state.meal.view,
        onRetry: notifier.refresh,
        data: (meal) => _RecipeView(
          meal: meal,
          have: state.have,
          isFavorite: state.isFavorite,
          hasReview: state.hasReview,
          notifier: notifier,
          embedded: embedded,
        ),
      ),
      // Loading and error states still need a way back (not in a pane,
      // where the list stays next to it).
      appBar: embedded || state.meal.view.hasValue ? null : AppBar(),
    );
  }
}

class _RecipeView extends StatelessWidget {
  const _RecipeView({
    required this.meal,
    required this.have,
    required this.isFavorite,
    required this.hasReview,
    required this.notifier,
    required this.embedded,
  });

  final Meal meal;
  final Set<String> have;
  final bool isFavorite;
  final bool hasReview;
  final MealDetailNotifier notifier;
  final bool embedded;

  Future<void> _addMissing(BuildContext context) async {
    final added = await notifier.addMissingToShoppingList();
    if (!context.mounted) return;
    if (added == 0) {
      context.showSnack('Everything is already on your shopping list');
      return;
    }
    context.showSnack(
      'Added $added ${added == 1 ? 'item' : 'items'}',
      action: SnackBarAction(
        label: 'Open',
        onPressed: () => context.go(Routes.shopping),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _build);

  Widget _build(BuildContext context, BoxConstraints constraints) {
    final missing = meal.ingredients.length - have.length;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          // A pane can be short (a phone in landscape): there the photo takes
          // at most 40% of its height, so the recipe itself stays in view.
          expandedHeight: embedded
              ? (constraints.maxHeight * 0.4).clamp(120.0, 220.0)
              : 300,
          // In a pane there is nothing to go back to: the list is beside it.
          automaticallyImplyLeading: !embedded,
          // Round translucent backgrounds keep the buttons visible on any
          // photo.
          // 4 dp around it leaves the full 48 x 48 dp tap target in the
          // 56 dp leading slot.
          leading: embedded
              ? null
              : Padding(
                  padding: const EdgeInsets.all(4),
                  child: BackButton(style: _onPhotoStyle(context)),
                ),
          actions: [
            FavoriteButton(
              isFavorite: isFavorite,
              onPressed: notifier.toggleFavorite,
              style: _onPhotoStyle(context),
            ),
            const SizedBox(width: 4),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Hero(
              tag: mealHeroTag(meal.id),
              child: MealImage(
                url: meal.thumbUrl,
                semanticLabel: 'Photo of ${meal.name}',
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverList.list(
            children: [
              Text(meal.name, style: context.textStyles.headlineSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (meal.category case final category?)
                    Chip(
                      avatar: const Icon(Icons.restaurant_menu, size: 18),
                      label: Text(category),
                    ),
                  if (meal.area case final area?)
                    Chip(
                      avatar: const Icon(Icons.public, size: 18),
                      label: Text(area),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'Ingredients (${meal.ingredients.length})',
                  style: context.textStyles.titleMedium,
                ),
              ),
              Text(
                'Tick what you already have',
                style: context.textStyles.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: meal.ingredients.length,
          itemBuilder: (context, index) {
            final ingredient = meal.ingredients[index];
            return _IngredientRow(
              ingredient: ingredient,
              checked: have.contains(ingredient.name),
              onChanged: () => notifier.toggleHave(ingredient.name),
            );
          },
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.list(
            children: [
              FilledButton.icon(
                onPressed: missing == 0 ? null : () => _addMissing(context),
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(
                  missing == 0
                      ? 'You have everything'
                      : 'Add missing to shopping list ($missing)',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.push(Routes.review(meal.id)),
                icon: Icon(
                  hasReview ? Icons.edit_note : Icons.rate_review_outlined,
                ),
                label: Text(hasReview ? 'Edit review' : 'Leave a review'),
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  'Instructions',
                  style: context.textStyles.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              for (final (index, step) in meal.steps.indexed)
                _Step(number: index + 1, text: step),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}

ButtonStyle _onPhotoStyle(BuildContext context) => IconButton.styleFrom(
  backgroundColor: context.colors.surface.withValues(alpha: 0.85),
  foregroundColor: context.colors.onSurface,
);

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    required this.ingredient,
    required this.checked,
    required this.onChanged,
  });

  final Ingredient ingredient;
  final bool checked;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final option = IngredientOption(name: ingredient.name);
    // The row's background changes smoothly when it is ticked.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      color: checked
          ? context.colors.secondaryContainer
          : context.colors.surface,
      // Its own transparent Material, so the tap ripple is drawn above the
      // animated background instead of under it.
      child: Material(
        type: MaterialType.transparency,
        child: CheckboxListTile(
          value: checked,
          onChanged: (_) => onChanged(),
          secondary: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: MealImage(
              url: option.smallImageUrl,
              width: 44,
              height: 44,
              fit: BoxFit.contain,
              semanticLabel: 'Picture of ${ingredient.name}',
            ),
          ),
          title: Text(ingredient.name),
          subtitle: ingredient.measure.isEmpty
              ? null
              : Text(ingredient.measure),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: context.colors.primaryContainer,
            foregroundColor: context.colors.onPrimaryContainer,
            child: Text('$number', style: context.textStyles.labelMedium),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: context.textStyles.bodyMedium)),
        ],
      ),
    );
  }
}
