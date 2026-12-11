import 'package:json_annotation/json_annotation.dart';

import 'catalog_dtos.dart';
import 'meal_dto.dart';
import 'meal_summary_dto.dart';

part 'responses.g.dart';

// TheMealDB wraps every list in an object, and returns `"meals": null`
// (not an empty array) when nothing is found. The lists are therefore
// nullable here; repositories turn null into an empty list.

@JsonSerializable(createToJson: false)
class MealsResponse {
  const MealsResponse({this.meals});

  factory MealsResponse.fromJson(Map<String, dynamic> json) =>
      _$MealsResponseFromJson(json);

  final List<MealDto>? meals;
}

@JsonSerializable(createToJson: false)
class MealSummariesResponse {
  const MealSummariesResponse({this.meals});

  factory MealSummariesResponse.fromJson(Map<String, dynamic> json) =>
      _$MealSummariesResponseFromJson(json);

  final List<MealSummaryDto>? meals;
}

@JsonSerializable(createToJson: false)
class CategoriesResponse {
  const CategoriesResponse({this.categories});

  factory CategoriesResponse.fromJson(Map<String, dynamic> json) =>
      _$CategoriesResponseFromJson(json);

  final List<CategoryDto>? categories;
}

@JsonSerializable(createToJson: false)
class AreasResponse {
  const AreasResponse({this.areas});

  factory AreasResponse.fromJson(Map<String, dynamic> json) =>
      _$AreasResponseFromJson(json);

  @JsonKey(name: 'meals')
  final List<AreaDto>? areas;
}

@JsonSerializable(createToJson: false)
class IngredientsResponse {
  const IngredientsResponse({this.ingredients});

  factory IngredientsResponse.fromJson(Map<String, dynamic> json) =>
      _$IngredientsResponseFromJson(json);

  @JsonKey(name: 'meals')
  final List<IngredientDto>? ingredients;
}
