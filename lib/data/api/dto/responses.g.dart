// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'responses.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MealsResponse _$MealsResponseFromJson(Map<String, dynamic> json) =>
    MealsResponse(
      meals: (json['meals'] as List<dynamic>?)
          ?.map((e) => MealDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

MealSummariesResponse _$MealSummariesResponseFromJson(
  Map<String, dynamic> json,
) => MealSummariesResponse(
  meals: (json['meals'] as List<dynamic>?)
      ?.map((e) => MealSummaryDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

CategoriesResponse _$CategoriesResponseFromJson(Map<String, dynamic> json) =>
    CategoriesResponse(
      categories: (json['categories'] as List<dynamic>?)
          ?.map((e) => CategoryDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

AreasResponse _$AreasResponseFromJson(Map<String, dynamic> json) =>
    AreasResponse(
      areas: (json['meals'] as List<dynamic>?)
          ?.map((e) => AreaDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

IngredientsResponse _$IngredientsResponseFromJson(Map<String, dynamic> json) =>
    IngredientsResponse(
      ingredients: (json['meals'] as List<dynamic>?)
          ?.map((e) => IngredientDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
