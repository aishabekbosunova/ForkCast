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
          const _LastUpdated(),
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
