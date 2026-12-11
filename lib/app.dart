import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'domain/models/app_settings.dart';
import 'ui/settings/settings_notifier.dart';
import 'ui/shell/app_lifecycle_notifier.dart';

/// Root widget: the themed app with the router. A StatefulWidget because it
/// owns the AppLifecycleListener (created in initState, disposed in
/// dispose); the decisions are made in [AppLifecycleNotifier].
class ForkcastApp extends ConsumerStatefulWidget {
  const ForkcastApp({super.key});

  @override
  ConsumerState<ForkcastApp> createState() => _ForkcastAppState();
}

class _ForkcastAppState extends ConsumerState<ForkcastApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: () => ref.read(appLifecycleProvider.notifier).onPaused(),
      onResume: () => ref.read(appLifecycleProvider.notifier).onResumed(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      settingsNotifierProvider.select((s) => s.themeMode),
    );
    return MaterialApp.router(
      title: 'Forkcast',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: switch (themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      routerConfig: ref.watch(routerProvider),
    );
  }
}
