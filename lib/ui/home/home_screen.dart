import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/meal_image.dart';
import '../../domain/models/category.dart';
import 'daily_meal_card.dart';
import 'daily_meal_notifier.dart';
import 'home_notifier.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeNotifierProvider);
    final notifier = ref.read(homeNotifierProvider.notifier);

    // Cached data on screen but the refresh failed: say so once.
    ref.listen(homeNotifierProvider.select((s) => s.showingCache), (
      previous,
      showingCache,
    ) {
      if (showingCache && previous != true) {
        context.showSnack('No connection — showing saved data');
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Forkcast'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: AsyncStateView<HomeData>(
        value: state.view,
        onRetry: notifier.refresh,
        isEmpty: (data) => data.isEmpty,
        empty: EmptyView(
          icon: Icons.restaurant_menu,
          message: 'Nothing to show yet',
          actionLabel: 'Retry',
          onAction: notifier.refresh,
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => Future.wait([
            notifier.refresh(),
            ref.read(dailyMealNotifierProvider.notifier).refresh(),
          ]),
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: DailyMealCard()),
              if (data.areas.isNotEmpty) ...[
                const _SectionTitle('World cuisines'),
                SliverToBoxAdapter(child: _CuisineChips(areas: data.areas)),
              ],
              if (data.categories.isNotEmpty) ...[
                const _SectionTitle('Categories'),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid.builder(
                    itemCount: data.categories.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.25,
                        ),
                    itemBuilder: (context, index) =>
                        _CategoryCard(category: data.categories[index]),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Semantics(
          header: true,
          child: Text(text, style: context.textStyles.titleMedium),
        ),
      ),
    );
  }
}

class _CuisineChips extends StatelessWidget {
  const _CuisineChips({required this.areas});

  final List<String> areas;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: areas.length,
        itemBuilder: (context, index) {
          final area = areas[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(area),
              tooltip: 'Show $area meals',
              onPressed: () => context.go(Routes.mealList('area', area)),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => context.go(Routes.mealList('category', category.name)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: MealImage(
                  url: category.thumbUrl,
                  fit: BoxFit.contain,
                  semanticLabel: 'Picture of ${category.name}',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Text(
                category.name,
                textAlign: TextAlign.center,
                style: context.textStyles.titleSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
