import 'package:json_annotation/json_annotation.dart';

part 'catalog_dtos.g.dart';

/// A category from `categories.php`.
@JsonSerializable(createToJson: false)
class CategoryDto {
  const CategoryDto({required this.name, this.thumbUrl, this.description});

  factory CategoryDto.fromJson(Map<String, dynamic> json) =>
      _$CategoryDtoFromJson(json);

  @JsonKey(name: 'strCategory')
  final String name;

  @JsonKey(name: 'strCategoryThumb')
  final String? thumbUrl;

  @JsonKey(name: 'strCategoryDescription')
  final String? description;
}

/// A cuisine from `list.php?a=list`.
@JsonSerializable(createToJson: false)
class AreaDto {
  const AreaDto({required this.name});

  factory AreaDto.fromJson(Map<String, dynamic> json) =>
      _$AreaDtoFromJson(json);

  @JsonKey(name: 'strArea')
  final String name;
}

/// An ingredient from `list.php?i=list`.
@JsonSerializable(createToJson: false)
class IngredientDto {
  const IngredientDto({required this.name, this.thumbUrl});

  factory IngredientDto.fromJson(Map<String, dynamic> json) =>
      _$IngredientDtoFromJson(json);

  @JsonKey(name: 'strIngredient')
  final String name;

  @JsonKey(name: 'strThumb')
  final String? thumbUrl;
}
