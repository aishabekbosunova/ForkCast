import '../../../domain/models/category.dart';
import '../../../domain/models/meal.dart';
import 'catalog_dtos.dart';
import 'meal_dto.dart';
import 'meal_summary_dto.dart';

// DTO -> domain mapping as extensions (Dart 3 extension methods).

extension MealDtoMapper on MealDto {
  Meal toDomain() => Meal(
    id: id,
    name: name,
    thumbUrl: thumbUrl,
    category: category,
    area: area,
    instructions: instructions,
    ingredients: [
      for (final i in ingredients) (name: i.name, measure: i.measure),
    ],
  );
}

extension MealSummaryDtoMapper on MealSummaryDto {
  MealSummary toDomain() => MealSummary(id: id, name: name, thumbUrl: thumbUrl);
}

extension CategoryDtoMapper on CategoryDto {
  Category toDomain() =>
      Category(name: name, thumbUrl: thumbUrl, description: description);
}

extension IngredientDtoMapper on IngredientDto {
  IngredientOption toDomain() =>
      IngredientOption(name: name, thumbUrl: thumbUrl);
}
