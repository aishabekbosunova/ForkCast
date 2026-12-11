import 'meal.dart';

/// One entry of the meal-of-the-day history.
class DailyMeal {
  const DailyMeal({
    required this.day,
    required this.meal,
    required this.fetchedAt,
  });

  /// The local calendar day (time is midnight).
  final DateTime day;

  /// Name, photo, category and cuisine (ingredients are not loaded here).
  final Meal meal;
  final DateTime fetchedAt;

  bool isFor(DateTime date) =>
      day.year == date.year && day.month == date.month && day.day == date.day;
}
