import 'package:flutter/material.dart';

import '../../domain/models/meal.dart';
import '../extensions/context_extensions.dart';
import 'meal_image.dart';

/// Hero tag shared by a meal's card photo and the recipe header, so the photo
/// flies from the grid into the recipe screen.
String mealHeroTag(String mealId) => 'meal-image-$mealId';

/// Grid card with a photo and the meal name.
class MealCard extends StatelessWidget {
  const MealCard({super.key, required this.meal, required this.onTap});

  final MealSummary meal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Hero(
                tag: mealHeroTag(meal.id),
                child: MealImage(
                  url: meal.previewUrl,
                  semanticLabel: 'Photo of ${meal.name}',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Text(
                meal.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.titleSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-column grid layout used by the meal lists.
const mealGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 220,
  mainAxisSpacing: 12,
  crossAxisSpacing: 12,
  childAspectRatio: 0.8,
);
