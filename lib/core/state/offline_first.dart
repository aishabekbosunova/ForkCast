import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/app_failure.dart';

/// Where the last network refresh of a screen stands.
sealed class RefreshStatus {
  const RefreshStatus();
}

final class RefreshRunning extends RefreshStatus {
  const RefreshRunning();
}

final class RefreshDone extends RefreshStatus {
  const RefreshDone();
}

final class RefreshFailed extends RefreshStatus {
  const RefreshFailed(this.failure);

  final AppFailure failure;
}

/// The state of an offline-first screen: what to render, plus whether the
/// data on screen is a cache shown because the refresh failed (the screen
/// then shows "No connection — showing saved data").
class OfflineFirstState<T> {
  const OfflineFirstState({required this.view, this.showingCache = false});

  const OfflineFirstState.loading() : this(view: const AsyncLoading());

  final AsyncValue<T> view;
  final bool showingCache;
}

/// The rule table from documentation section 4: an empty cache plus a failed
/// refresh is an error with Retry, never the empty state.
///
/// | Cache     | Last refresh | Result                         |
/// |-----------|--------------|--------------------------------|
/// | not empty | any          | data (+ showingCache if failed)|
/// | empty     | running      | loading                        |
/// | empty     | failed       | error                          |
/// | empty     | done         | data (rendered as empty)       |
///
/// [cached] is null until the database stream emitted its first value.
OfflineFirstState<T> combineCacheAndRefresh<T>({
  required T? cached,
  required bool Function(T value) isEmpty,
  required RefreshStatus refresh,
}) {
  if (cached == null) return OfflineFirstState<T>.loading();
  if (!isEmpty(cached)) {
    return OfflineFirstState(
      view: AsyncData(cached),
      showingCache: refresh is RefreshFailed,
    );
  }
  return switch (refresh) {
    RefreshRunning() => OfflineFirstState<T>.loading(),
    RefreshFailed(:final failure) => OfflineFirstState(
      view: AsyncError(failure, StackTrace.current),
    ),
    RefreshDone() => OfflineFirstState(view: AsyncData(cached)),
  };
}
