import 'meal.dart';

enum FavoriteStatus {
  wantToTry('Want to try'),
  cooked('Cooked');

  const FavoriteStatus(this.label);

  final String label;
}

/// A saved meal, optionally with a review.
class Favorite {
  const Favorite({
    required this.meal,
    required this.addedAt,
    required this.status,
    this.rating,
    this.note,
    this.cookedOn,
  });

  final MealSummary meal;
  final DateTime addedAt;
  final FavoriteStatus status;

  /// 1..5, null when there is no review yet.
  final int? rating;
  final String? note;
  final DateTime? cookedOn;

  bool get hasReview => rating != null;
}
