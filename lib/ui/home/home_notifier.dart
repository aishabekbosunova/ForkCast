import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_failure.dart';
import '../../core/state/offline_first.dart';
import '../../di/providers.dart';
import '../../domain/models/category.dart';
import 'daily_meal_notifier.dart';

/// What Home shows.
class HomeData {
  const HomeData({required this.categories, required this.areas});

  final List<Category> categories;
  final List<String> areas;

  bool get isEmpty => categories.isEmpty && areas.isEmpty;
}

/// Home's state holder. Reads categories and cuisines from the database and
/// refreshes them from the API; the screen only renders the result.
class HomeNotifier extends Notifier<OfflineFirstState<HomeData>> {
  List<Category>? _categories;
  List<String>? _areas;
  RefreshStatus _refresh = const RefreshRunning();

  @override
  OfflineFirstState<HomeData> build() {
    final repository = ref.watch(mealRepositoryProvider);
    final subscriptions = [
      repository.watchCategories().listen((rows) {
        _categories = rows;
        _emit();
      }),
      repository.watchAreas().listen((rows) {
        _areas = rows;
        _emit();
      }),
    ];
    ref.onDispose(() {
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    // Start after build returns; state cannot change during build. The
    // meal-of-the-day card starts its own load, so it is not repeated here.
    Future.microtask(() => refresh(includeDailyMeal: false));
    return const OfflineFirstState.loading();
  }

  void _emit() {
    final categories = _categories;
    final areas = _areas;
    state = combineCacheAndRefresh(
      cached: (categories == null || areas == null)
          ? null
          : HomeData(categories: categories, areas: areas),
      isEmpty: (data) => data.isEmpty,
      refresh: _refresh,
    );
  }

  /// Fetches categories and cuisines, and the meal of the day when today's
  /// is missing. Used by pull-to-refresh, Retry and the app lifecycle (on
  /// return after 30 minutes or on a new day).
  Future<void> refresh({bool includeDailyMeal = true}) async {
    if (!ref.mounted) return;
    if (includeDailyMeal) {
      unawaited(ref.read(dailyMealNotifierProvider.notifier).refresh());
    }
    _refresh = const RefreshRunning();
    _emit();
    final repository = ref.read(mealRepositoryProvider);
    try {
      await Future.wait([
        repository.refreshCategories(),
        repository.refreshAreas(),
      ]);
      _refresh = const RefreshDone();
    } on AppFailure catch (failure) {
      _refresh = RefreshFailed(failure);
    }
    if (ref.mounted) _emit();
  }
}

final homeNotifierProvider =
    NotifierProvider<HomeNotifier, OfflineFirstState<HomeData>>(
      HomeNotifier.new,
    );
