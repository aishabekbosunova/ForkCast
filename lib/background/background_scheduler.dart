import 'package:workmanager/workmanager.dart';

/// Names shared by the scheduler and the callback dispatcher.
abstract final class BackgroundTasks {
  static const dailyMeal = 'dailyMealTask';
  static const periodicName = 'daily-meal';
  static const oneOffName = 'daily-meal-now';

  /// inputData key: the manual run replaces today's meal with a new one.
  static const replaceTodayKey = 'replaceToday';
}

/// WorkManager registration, behind an interface so tests use a fake.
abstract interface class BackgroundScheduler {
  /// Registers the daily task (24 h, needs a network; Wi-Fi only if set).
  Future<void> schedule({required bool wifiOnly});

  /// New constraints: cancel, then register again (documentation section 8).
  Future<void> reschedule({required bool wifiOnly});

  Future<void> cancel();

  /// The same task once, within seconds ("Refresh meal of the day now").
  Future<void> runNow();
}

class WorkmanagerScheduler implements BackgroundScheduler {
  WorkmanagerScheduler([Workmanager? workmanager])
    : _workmanager = workmanager ?? Workmanager();

  final Workmanager _workmanager;

  @override
  Future<void> schedule({required bool wifiOnly}) =>
      _workmanager.registerPeriodicTask(
        BackgroundTasks.periodicName,
        BackgroundTasks.dailyMeal,
        frequency: const Duration(hours: 24),
        constraints: Constraints(
          networkType: wifiOnly ? NetworkType.unmetered : NetworkType.connected,
        ),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );

  @override
  Future<void> reschedule({required bool wifiOnly}) async {
    await cancel();
    await schedule(wifiOnly: wifiOnly);
  }

  @override
  Future<void> cancel() =>
      _workmanager.cancelByUniqueName(BackgroundTasks.periodicName);

  @override
  Future<void> runNow() => _workmanager.registerOneOffTask(
    BackgroundTasks.oneOffName,
    BackgroundTasks.dailyMeal,
    inputData: {BackgroundTasks.replaceTodayKey: true},
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );
}
