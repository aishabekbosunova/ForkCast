import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/app_failure.dart';
import 'error_view.dart';

/// One widget for the four states of every data screen (core requirement 9):
/// loading, error with Retry, empty and data.
///
/// A refresh in the background keeps showing the old data (Riverpod keeps the
/// value in [AsyncData] while `isLoading` is true), so the screen never
/// flashes a spinner over content it already has.
class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.empty,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;

  /// Decides whether loaded data counts as empty. Without it, data is never
  /// empty.
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (value) {
      AsyncData(:final value) =>
        (empty != null && (isEmpty?.call(value) ?? false))
            ? empty!
            : data(value),
      AsyncError(:final error, :final stackTrace) => ErrorView(
        failure: error is AppFailure ? error : _unexpected(error, stackTrace),
        onRetry: onRetry,
      ),
      AsyncLoading() => const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading'),
      ),
    };
  }

  /// An error that is not an [AppFailure] is a bug: log it in debug builds,
  /// show the generic message to the user.
  static UnknownFailure _unexpected(Object error, StackTrace stackTrace) {
    assert(() {
      debugPrint('Unexpected error: $error\n$stackTrace');
      return true;
    }());
    return UnknownFailure(error);
  }
}
