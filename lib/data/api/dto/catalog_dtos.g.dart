// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CategoryDto _$CategoryDtoFromJson(Map<String, dynamic> json) => CategoryDto(
  name: json['strCategory'] as String,
  thumbUrl: json['strCategoryThumb'] as String?,
  description: json['strCategoryDescription'] as String?,
);

AreaDto _$AreaDtoFromJson(Map<String, dynamic> json) =>
    AreaDto(name: json['strArea'] as String);

IngredientDto _$IngredientDtoFromJson(Map<String, dynamic> json) =>
    IngredientDto(
      name: json['strIngredient'] as String,
      thumbUrl: json['strThumb'] as String?,
    );
