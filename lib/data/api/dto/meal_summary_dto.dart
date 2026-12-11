import 'package:json_annotation/json_annotation.dart';

part 'meal_summary_dto.g.dart';

/// A meal from `filter.php`: only id, name and photo.
@JsonSerializable(createToJson: false)
class MealSummaryDto {
  const MealSummaryDto({required this.id, required this.name, this.thumbUrl});

  factory MealSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$MealSummaryDtoFromJson(json);

  @JsonKey(name: 'idMeal')
  final String id;

  @JsonKey(name: 'strMeal')
  final String name;

  @JsonKey(name: 'strMealThumb')
  final String? thumbUrl;
}
