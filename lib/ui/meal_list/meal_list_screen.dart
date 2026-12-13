import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/meal_card.dart';
import '../../domain/models/meal.dart';
import '../meal_detail/meal_detail_screen.dart';
import 'meal_list_notifier.dart';

/// Wider than this (in dp), the list and the recipe are shown side by side.
const listDetailBreakpoint = 600.0;

/// Meals of a category or a cuisine: `/home/list/:type/:value`.
///
/// Adaptive layout: on a phone in portrait a tap opens the recipe screen; on
/// a screen wider than [listDetailBreakpoint] (a phone in landscape, a
/// tablet) the grid stays on the left and the chosen recipe opens on the
/// right.
class MealListScreen extends ConsumerWidget {
  const MealListScreen({super.key, required this.type, required this.value});

  final String type;
  final String value;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (type: type, value: value);
    final provider = mealListNotifierProvider(args);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final selectedId = ref.watch(mealListSelectionProvider(args));
    final selection = ref.read(mealListSelectionProvider(args).notifier);

    ref.listen(provider.select((s) => s.showingCache), (previous, cache) {
      if (cache && previous != true) {
        context.showSnack('No connection — showing saved data');
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(value)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > listDetailBreakpoint;
          final list = AsyncStateView<List<MealSummary>>(
            value: state.view,
            onRetry: notifier.refresh,
            isEmpty: (meals) => meals.isEmpty,
            empty: EmptyView(
              icon: Icons.no_meals_outlined,
              message: type == 'area'
                  ? 'No meals in this cuisine yet'
                  : 'No meals in this category yet',
            ),
            data: (meals) => RefreshIndicator(
              onRefresh: notifier.refresh,
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: mealGridDelegate,
                itemCount: meals.length,
                itemBuilder: (context, index) {
                  final meal = meals[index];
                  return MealCard(
                    meal: meal,
                    selected: wide && meal.id == selectedId,
                    onTap: wide
                        ? () => selection.select(meal.id)
                        : () => context.push(Routes.meal(meal.id)),
                  );
                },
              ),
            ),
          );
          if (!wide) return list;

          // The list takes about 40% of the width, within 280-420 dp.
          final listWidth = (constraints.maxWidth * 0.4).clamp(280.0, 420.0);
          return Row(
            children: [
              SizedBox(width: listWidth, child: list),
              const VerticalDivider(width: 1),
              Expanded(
                child: selectedId == null
                    ? const EmptyView(
                        icon: Icons.menu_book_outlined,
                        message: 'Choose a meal to see its recipe',
                      )
                    // The card in the grid already carries this meal's hero
                    // tag; heroes are off in the pane so the tag stays unique.
                    : HeroMode(
                        enabled: false,
                        child: MealDetailScreen(
                          key: ValueKey(selectedId),
                          mealId: selectedId,
                          embedded: true,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
