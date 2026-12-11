import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../home/home_notifier.dart';
import '../settings/settings_notifier.dart';

/// Decides what to do when the app goes to the background and comes back
/// (core requirement 6). The root widget only forwards the events.
///
/// State: when the app went to the background (null while in front).
class AppLifecycleNotifier extends Notifier<DateTime?> {
  /// Away longer than this: data on screen may be stale.
  static const refreshAfter = Duration(minutes: 30);

  @override
  DateTime? build() => null;

  DateTime _now() => ref.read(clockProvider)();

  void onPaused() => state = _now();

  Future<void> onResumed() async {
    final pausedAt = state;
    state = null;
    // The user may have allowed notifications in system settings meanwhile.
    ref.read(notificationPermissionProvider.notifier).recheck();
    if (pausedAt == null) return;

    final now = _now();
    final newDay =
        now.year != pausedAt.year ||
        now.month != pausedAt.month ||
        now.day != pausedAt.day;
    if (newDay || now.difference(pausedAt) > refreshAfter) {
      // New categories, and a new meal of the day after midnight.
      await ref.read(homeNotifierProvider.notifier).refresh();
    }
  }
}

final appLifecycleProvider = NotifierProvider<AppLifecycleNotifier, DateTime?>(
  AppLifecycleNotifier.new,
);
