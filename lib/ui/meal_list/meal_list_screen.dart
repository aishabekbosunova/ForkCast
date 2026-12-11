import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/meal_card.dart';
import '../../domain/models/meal.dart';
import 'meal_list_notifier.dart';

/// Meals of a category or a cuisine: `/home/list/:type/:value`.
class MealListScreen extends ConsumerWidget {
  const MealListScreen({super.key, required this.type, required this.value});

  final String type;
  final String value;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = mealListNotifierProvider((type: type, value: value));
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    ref.listen(provider.select((s) => s.showingCache), (previous, cache) {
      if (cache && previous != true) {
        context.showSnack('No connection — showing saved data');
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(value)),
      body: AsyncStateView<List<MealSummary>>(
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
                onTap: () => context.push(Routes.meal(meal.id)),
              );
            },
          ),
        ),
      ),
    );
  }
}
