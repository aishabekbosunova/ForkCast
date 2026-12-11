import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/models/favorite.dart';

/// What the form opens with: the meal's name for the title and the existing
/// review (null = a new review).
typedef ReviewFormData = ({String mealName, Review? review});

/// Note limit check for the form's TextFormField.
String? validateReviewNote(String? value) {
  if ((value?.trim().length ?? 0) > Review.noteMaxLength) {
    return 'At most ${Review.noteMaxLength} characters';
  }
  return null;
}

/// Loads the existing review first (the form shows a progress indicator
/// meanwhile), then saves or deletes it.
class ReviewFormNotifier extends AsyncNotifier<ReviewFormData> {
  ReviewFormNotifier(this.mealId);

  final String mealId;

  @override
  Future<ReviewFormData> build() async {
    final meal = await ref.read(mealRepositoryProvider).watchMeal(mealId).first;
    final review = await ref
        .read(favoritesRepositoryProvider)
        .getReview(mealId);
    return (mealName: meal?.name ?? 'Recipe', review: review);
  }

  /// Today in local time, from the app clock (fixed in tests).
  DateTime get today {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> save(Review review) =>
      ref.read(favoritesRepositoryProvider).saveReview(mealId, review);

  Future<void> delete() =>
      ref.read(favoritesRepositoryProvider).deleteReview(mealId);
}

final reviewFormNotifierProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewFormNotifier, ReviewFormData, String>(ReviewFormNotifier.new);
