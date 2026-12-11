import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/error/app_failure.dart';
import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/meal_card.dart';
import '../../core/widgets/meal_image.dart';
import '../../domain/models/daily_meal.dart';
import 'daily_meal_notifier.dart';

/// Large card at the top of Home.
class DailyMealCard extends ConsumerWidget {
  const DailyMealCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dailyMealNotifierProvider);
    final notifier = ref.read(dailyMealNotifierProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: switch (state.view) {
          AsyncData(:final value) => _Content(
            meal: value,
            fromEarlierDay: notifier.isFromEarlierDay(value),
          ),
          AsyncError(:final error) => SizedBox(
            height: 260,
            child: ErrorView(
              failure: error is AppFailure ? error : UnknownFailure(error),
              onRetry: notifier.refresh,
            ),
          ),
          AsyncLoading() => const SizedBox(
            height: 260,
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading the meal of the day',
              ),
            ),
          ),
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.meal, required this.fromEarlierDay});

  final DailyMeal meal;
  final bool fromEarlierDay;

  @override
  Widget build(BuildContext context) {
    final recipe = meal.meal;
    final label = fromEarlierDay
        ? 'From ${DateFormat.MMMd().format(meal.day)}'
        : 'Meal of the day';
    final details = [?recipe.category, ?recipe.area].join(' · ');
    return InkWell(
      onTap: () => context.push(Routes.meal(recipe.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Hero(
              tag: mealHeroTag(recipe.id),
              child: MealImage(
                url: recipe.thumbUrl,
                semanticLabel: 'Photo of ${recipe.name}',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      fromEarlierDay ? Icons.history : Icons.wb_sunny_outlined,
                      size: 18,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 6),
                    // Wraps instead of overflowing at large font sizes.
                    Flexible(
                      child: Text(
                        label,
                        style: context.textStyles.labelLarge?.copyWith(
                          color: context.colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(recipe.name, style: context.textStyles.titleLarge),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    details,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
