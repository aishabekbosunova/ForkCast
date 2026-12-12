import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Called with the meal id when the user taps a meal-of-the-day
/// notification.
typedef MealTapHandler = void Function(String mealId);

/// Local notifications, behind an interface so tests use a fake.
abstract interface class NotificationService {
  /// Sets up the plugin and the channel. [onTap] is for the running app; the
  /// background task passes nothing.
  Future<void> initialize({MealTapHandler? onTap});

  /// The meal id of the notification that launched the app (cold start).
  Future<String?> launchMealId();

  /// Android 13+: asks the user. Returns whether notifications are allowed.
  Future<bool> requestPermission();

  Future<bool> isPermissionGranted();

  Future<void> showDailyMeal({required String mealId, required String name});
}

/// flutter_local_notifications implementation.
class LocalNotificationService implements NotificationService {
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channel = AndroidNotificationChannel(
    'daily_meal',
    'Meal of the day',
    description: 'One recipe suggestion a day',
  );

  /// One id: a new meal of the day replaces yesterday's notification.
  static const _dailyMealNotificationId = 1;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize({MealTapHandler? onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(
          '@drawable/ic_launcher_monochrome',
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final mealId = response.payload;
        if (mealId != null && mealId.isNotEmpty) onTap?.call(mealId);
      },
    );
    await _android?.createNotificationChannel(_channel);
  }

  @override
  Future<String?> launchMealId() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final mealId = details.notificationResponse?.payload;
    return (mealId == null || mealId.isEmpty) ? null : mealId;
  }

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> isPermissionGranted() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<void> showDailyMeal({required String mealId, required String name}) =>
      _plugin.show(
        id: _dailyMealNotificationId,
        title: 'Meal of the day: $name',
        body: 'Tap to open the recipe',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
          ),
        ),
        payload: mealId,
      );
}
