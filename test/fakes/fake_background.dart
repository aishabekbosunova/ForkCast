import 'package:forkcast/background/background_scheduler.dart';
import 'package:forkcast/background/notification_service.dart';

/// Records what would be registered with WorkManager.
class FakeBackgroundScheduler implements BackgroundScheduler {
  final calls = <String>[];

  @override
  Future<void> schedule({required bool wifiOnly}) async =>
      calls.add('schedule(wifiOnly: $wifiOnly)');

  @override
  Future<void> reschedule({required bool wifiOnly}) async =>
      calls.add('reschedule(wifiOnly: $wifiOnly)');

  @override
  Future<void> cancel() async => calls.add('cancel');

  @override
  Future<void> runNow() async => calls.add('runNow');
}

/// Notifications without a device. [granted] is what the "user" answers.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({this.granted = true});

  bool granted;
  int permissionChecks = 0;
  final shown = <String>[];

  @override
  Future<void> initialize({MealTapHandler? onTap}) async {}

  @override
  Future<String?> launchMealId() async => null;

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<bool> isPermissionGranted() async {
    permissionChecks++;
    return granted;
  }

  @override
  Future<void> showDailyMeal({
    required String mealId,
    required String name,
  }) async => shown.add(mealId);
}
