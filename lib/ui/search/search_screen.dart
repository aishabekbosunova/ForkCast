import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/meal_card.dart';
import '../../core/widgets/meal_image.dart';
import '../../domain/models/meal.dart';
import 'search_notifier.dart';

/// The Search tab. A StatefulWidget because it owns the text controllers;
/// everything else lives in [SearchNotifier].
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _name;
  late final TextEditingController _ingredientFilter;

  @override
  void initState() {
    super.initState();
    final state = ref.read(searchNotifierProvider);
    _name = TextEditingController(text: state.query);
    _ingredientFilter = TextEditingController(text: state.ingredientFilter);
  }

  @override
  void dispose() {
    _name.dispose();
    _ingredientFilter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchNotifierProvider);
    final notifier = ref.read(searchNotifierProvider.notifier);
    final byName = state.mode == SearchMode.byName;

    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<SearchMode>(
              segments: const [
                ButtonSegment(
                  value: SearchMode.byName,
                  icon: Icon(Icons.restaurant_menu),
                  label: Text('By name'),
                ),
                ButtonSegment(
                  value: SearchMode.byIngredient,
                  icon: Icon(Icons.egg_outlined),
                  label: Text('By ingredient'),
                ),
              ],
              selected: {state.mode},
              onSelectionChanged: (modes) => notifier.setMode(modes.single),
            ),
          ),
          if (byName || state.selectedIngredient == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: byName
                  ? _SearchField(
                      key: const ValueKey('name-field'),
                      controller: _name,
                      hint: 'Meal name, e.g. chicken',
                      onChanged: notifier.setQuery,
                    )
                  : _SearchField(
                      key: const ValueKey('ingredient-field'),
                      controller: _ingredientFilter,
                      hint: 'Filter ingredients',
                      onChanged: notifier.setIngredientFilter,
                    ),
            ),
          // Thin bar over the old results while a request runs.
          SizedBox(
            height: 3,
            child: state.isSearching
                ? const LinearProgressIndicator(semanticsLabel: 'Searching')
                : null,
          ),
          Expanded(
            child: byName
                ? _NameResults(state: state, notifier: notifier)
                : _IngredientMode(state: state, notifier: notifier),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
      ),
    );
  }
}

class _NameResults extends StatelessWidget {
  const _NameResults({required this.state, required this.notifier});

  final SearchState state;
  final SearchNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final results = state.results;
    if (state.query.isEmpty) {
      return const EmptyView(icon: Icons.search, message: 'Enter a meal name');
    }
    if (results == null) {
      // First search for this text is still waiting or running.
      return const SizedBox.shrink();
    }
    return _MealResults(
      results: results,
      emptyMessage: 'Nothing found for "${state.query}"',
      onRetry: notifier.retry,
    );
  }
}

class _IngredientMode extends StatelessWidget {
  const _IngredientMode({required this.state, required this.notifier});

  final SearchState state;
  final SearchNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final selected = state.selectedIngredient;
    if (selected != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: InputChip(
              avatar: ClipOval(
                child: MealImage(
                  url: IngredientOption(name: selected).smallImageUrl,
                  semanticLabel: '',
                ),
              ),
              label: Text(selected),
              deleteButtonTooltipMessage: 'Back to ingredients',
              onDeleted: notifier.clearIngredient,
            ),
          ),
          Expanded(
            child: state.results == null
                ? const SizedBox.shrink()
                : _MealResults(
                    results: state.results!,
                    emptyMessage: 'No meals with $selected',
                    onRetry: notifier.retry,
                  ),
          ),
        ],
      );
    }

    final ingredients = state.ingredients;
    if (ingredients == null) return const SizedBox.shrink();
    return AsyncStateView<List<IngredientOption>>(
      value: ingredients,
      onRetry: notifier.loadIngredients,
      isEmpty: (_) => state.filteredIngredients.isEmpty,
      empty: EmptyView(
        icon: Icons.egg_outlined,
        message: 'No ingredient matches "${state.ingredientFilter.trim()}"',
      ),
      data: (_) {
        final options = state.filteredIngredients;
        return ListView.builder(
          itemCount: options.length,
          itemBuilder: (context, index) {
            final option = options[index];
            return ListTile(
              leading: MealImage(
                url: option.smallImageUrl,
                width: 40,
                height: 40,
                fit: BoxFit.contain,
                semanticLabel: '',
              ),
              title: Text(option.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => notifier.selectIngredient(option.name),
            );
          },
        );
      },
    );
  }
}

class _MealResults extends StatelessWidget {
  const _MealResults({
    required this.results,
    required this.emptyMessage,
    required this.onRetry,
  });

  final AsyncValue<List<MealSummary>> results;
  final String emptyMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AsyncStateView<List<MealSummary>>(
      value: results,
      onRetry: onRetry,
      isEmpty: (meals) => meals.isEmpty,
      empty: EmptyView(icon: Icons.search_off, message: emptyMessage),
      data: (meals) => GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: mealGridDelegate,
        itemCount: meals.length,
        itemBuilder: (context, index) {
          final meal = meals[index];
          return MealCard(
            meal: meal,
            onTap: () {
              // Otherwise the keyboard comes back over the tabs on return.
              FocusScope.of(context).unfocus();
              context.push(Routes.meal(meal.id));
            },
          );
        },
      ),
    );
  }
}
