import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_failure.dart';
import '../../core/state/offline_first.dart';
import '../../di/providers.dart';
import '../../domain/models/daily_meal.dart';

/// The meal-of-the-day card on Home.
///
/// Rules (documentation section 4.1): show today's row; if there is none,
/// fetch a random meal and store it as today's; if that fails, show the most
/// recent row labelled "From {date}". The card is an error with Retry only
/// when the table is empty and the fetch failed.
class DailyMealNotifier extends Notifier<OfflineFirstState<DailyMeal>> {
  ({DailyMeal? meal})? _latest;
  RefreshStatus _refresh = const RefreshRunning();
  bool _started = false;

  @override
  OfflineFirstState<DailyMeal> build() {
    final subscription = ref
        .watch(mealRepositoryProvider)
        .watchLatestDailyMeal()
        .listen((meal) {
          _latest = (meal: meal);
          if (!_started) {
            _started = true;
            unawaited(refresh());
            return;
          }
          _emit();
        });
    ref.onDispose(subscription.cancel);
    return const OfflineFirstState.loading();
  }

  DateTime get _today => ref.read(clockProvider)();

  /// True when the card shows an earlier day's meal ("From {date}").
  bool isFromEarlierDay(DailyMeal meal) => !meal.isFor(_today);

  void _emit() {
    final combined = combineCacheAndRefresh(
      cached: _latest,
      isEmpty: (latest) => latest.meal == null,
      refresh: _refresh,
    );
    state = OfflineFirstState(
      view: switch (combined.view) {
        AsyncData(:final value) => AsyncData(value.meal!),
        AsyncError(:final error, :final stackTrace) => AsyncError(
          error,
          stackTrace,
        ),
        AsyncLoading() => const AsyncLoading(),
      },
      showingCache: combined.showingCache,
    );
  }

  /// Fetches today's meal when it is missing (Retry, pull-to-refresh, and
  /// the app lifecycle after midnight). Does nothing when today's row exists.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    if (_latest?.meal?.isFor(_today) ?? false) {
      _refresh = const RefreshDone();
      _emit();
      return;
    }
    _refresh = const RefreshRunning();
    _emit();
    try {
      await ref.read(mealRepositoryProvider).refreshDailyMeal();
      _refresh = const RefreshDone();
    } on AppFailure catch (failure) {
      _refresh = RefreshFailed(failure);
    }
    if (ref.mounted) _emit();
  }
}

final dailyMealNotifierProvider =
    NotifierProvider<DailyMealNotifier, OfflineFirstState<DailyMeal>>(
      DailyMealNotifier.new,
    );
