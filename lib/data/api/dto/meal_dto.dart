import 'package:json_annotation/json_annotation.dart';

part 'meal_dto.g.dart';

/// A full recipe from `lookup.php`, `search.php` or `random.php`.
///
/// Fields are nullable where TheMealDB may leave them out, so an incomplete
/// response never crashes the parser.
@JsonSerializable(createToJson: false)
class MealDto {
  const MealDto({
    required this.id,
    required this.name,
    this.category,
    this.area,
    this.instructions,
    this.thumbUrl,
    this.ingredients = const [],
  });

  factory MealDto.fromJson(Map<String, dynamic> json) =>
      _$MealDtoFromJson(json);

  @JsonKey(name: 'idMeal')
  final String id;

  @JsonKey(name: 'strMeal')
  final String name;

  @JsonKey(name: 'strCategory')
  final String? category;

  @JsonKey(name: 'strArea')
  final String? area;

  @JsonKey(name: 'strInstructions')
  final String? instructions;

  @JsonKey(name: 'strMealThumb')
  final String? thumbUrl;

  /// The API sends ingredients as 20 numbered field pairs
  /// (`strIngredient1..20`, `strMeasure1..20`), some empty or null.
  /// [readIngredients] collects them into one list.
  @JsonKey(readValue: readIngredients)
  final List<MealIngredientDto> ingredients;
}

/// One ingredient line of a recipe.
@JsonSerializable(createToJson: false)
class MealIngredientDto {
  const MealIngredientDto({required this.name, required this.measure});

  factory MealIngredientDto.fromJson(Map<String, dynamic> json) =>
      _$MealIngredientDtoFromJson(json);

  final String name;
  final String measure;
}

/// `readValue` for [MealDto.ingredients]: turns the 20 numbered fields into a
/// list, skipping empty and null names.
Object? readIngredients(Map<dynamic, dynamic> json, String _) {
  final result = <Map<String, String>>[];
  for (var i = 1; i <= 20; i++) {
    final name = (json['strIngredient$i'] as String?)?.trim() ?? '';
    if (name.isEmpty) continue;
    final measure = (json['strMeasure$i'] as String?)?.trim() ?? '';
    result.add({'name': name, 'measure': measure});
  }
  return result;
}
