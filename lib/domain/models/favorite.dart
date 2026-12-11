import 'meal.dart';

enum FavoriteStatus {
  wantToTry('Want to try'),
  cooked('Cooked');

  const FavoriteStatus(this.label);

  final String label;
}

/// A user's review of a meal they cooked.
class Review {
  const Review({required this.rating, required this.cookedOn, this.note});

  /// Limit from documentation section 4.5.
  static const noteMaxLength = 500;

  /// 1..5.
  final int rating;
  final DateTime cookedOn;
  final String? note;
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

/// What the recipe screen needs to know about a meal's favorite row.
typedef FavoriteState = ({bool isFavorite, bool hasReview});
