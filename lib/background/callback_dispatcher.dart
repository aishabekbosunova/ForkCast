import 'dart:ui';

import 'package:workmanager/workmanager.dart';

import 'background_scheduler.dart';
import 'daily_meal_task.dart';

/// WorkManager runs this in a background isolate, even when the app is
/// closed. It must be a top-level function kept by the compiler.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    // Plugins (database files, notifications) in this isolate.
    DartPluginRegistrant.ensureInitialized();
    return switch (task) {
      BackgroundTasks.dailyMeal => runDailyMealTaskInBackground(
        replaceToday: inputData?[BackgroundTasks.replaceTodayKey] == true,
      ),
      // Unknown or outdated task names: report done so they are not retried.
      _ => Future.value(true),
    };
  });
}
