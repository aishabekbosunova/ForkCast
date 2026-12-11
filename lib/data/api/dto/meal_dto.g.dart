// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'meal_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MealDto _$MealDtoFromJson(Map<String, dynamic> json) => MealDto(
  id: json['idMeal'] as String,
  name: json['strMeal'] as String,
  category: json['strCategory'] as String?,
  area: json['strArea'] as String?,
  instructions: json['strInstructions'] as String?,
  thumbUrl: json['strMealThumb'] as String?,
  ingredients:
      (readIngredients(json, 'ingredients') as List<dynamic>?)
          ?.map((e) => MealIngredientDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

MealIngredientDto _$MealIngredientDtoFromJson(Map<String, dynamic> json) =>
    MealIngredientDto(
      name: json['name'] as String,
      measure: json['measure'] as String,
    );
