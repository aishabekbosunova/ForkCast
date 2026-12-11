import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/config/app_info.dart';
import '../../core/extensions/context_extensions.dart';
import '../../domain/models/app_settings.dart';
import 'settings_notifier.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _Section('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<AppThemeMode>(
              segments: const [
                ButtonSegment(
                  value: AppThemeMode.system,
                  icon: Icon(Icons.brightness_auto),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: AppThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: AppThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Dark'),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (modes) =>
                  notifier.setThemeMode(modes.single),
            ),
          ),
          const _Section('Meal of the day'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Meal of the day'),
            subtitle: const Text('A new recipe every day, with a notification'),
            value: settings.dailyMealEnabled,
            onChanged: notifier.setDailyMealEnabled,
          ),
          if (settings.dailyMealEnabled) const _PermissionHint(),
          SwitchListTile(
            secondary: const Icon(Icons.wifi),
            title: const Text('Wi-Fi only'),
            subtitle: const Text('Download the daily recipe only on Wi-Fi'),
            value: settings.wifiOnly,
            onChanged: settings.dailyMealEnabled ? notifier.setWifiOnly : null,
          ),
          const _LastUpdated(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh meal of the day now'),
              onPressed: () async {
                await notifier.refreshDailyMealNow();
                if (context.mounted) {
                  context.showSnack(
                    'Refreshing in the background — the card updates in a '
                    'few seconds',
                  );
                }
              },
            ),
          ),
          const _Section('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Forkcast'),
            subtitle: Text('Version $appVersion'),
          ),
          const ListTile(
            leading: Icon(Icons.public),
            title: Text('Data: TheMealDB'),
            subtitle: Text('www.themealdb.com — free recipe API'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.textStyles.titleSmall?.copyWith(
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

/// Shown when the daily task is on but notifications are not allowed.
class _PermissionHint extends ConsumerWidget {
  const _PermissionHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(notificationPermissionProvider).value;
    if (allowed != false) return const SizedBox.shrink();
    return ListTile(
      leading: Icon(
        Icons.notifications_off_outlined,
        color: context.colors.error,
      ),
      title: const Text('Notifications are turned off in system settings'),
      subtitle: const Text(
        'The meal of the day still updates; you just will not be notified.',
      ),
    );
  }
}

/// The visible result of the background task.
class _LastUpdated extends ConsumerWidget {
  const _LastUpdated();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(latestDailyMealProvider).value;
    final text = latest == null
        ? 'Not updated yet'
        : '${DateFormat.yMMMd().add_Hm().format(latest.fetchedAt)}'
              ' — ${latest.meal.name}';
    return ListTile(
      leading: const Icon(Icons.update),
      title: const Text('Last updated'),
      subtitle: Text(text),
    );
  }
}
