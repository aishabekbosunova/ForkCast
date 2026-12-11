import 'package:flutter/material.dart';

import '../error/app_failure.dart';
import '../extensions/context_extensions.dart';

/// Full-screen error with a Retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.failure, this.onRetry});

  final AppFailure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // Exhaustive switch: adding a new AppFailure type is a compile error here
    // until it gets a text and an icon.
    final (IconData icon, String title, String message) = switch (failure) {
      NetworkFailure() => (
        Icons.wifi_off_rounded,
        'No connection',
        'Check your internet connection and try again.',
      ),
      ServerFailure(:final statusCode) => (
        Icons.cloud_off_rounded,
        'Server error',
        'TheMealDB is not responding properly'
            '${statusCode == null ? '' : ' (code $statusCode)'}.',
      ),
      NotFoundFailure() => (
        Icons.search_off_rounded,
        'Not found',
        'This item does not exist anymore.',
      ),
      UnknownFailure() => (
        Icons.error_outline_rounded,
        'Something went wrong',
        'Please try again.',
      ),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: context.colors.error),
            const SizedBox(height: 16),
            Text(title, style: context.textStyles.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
