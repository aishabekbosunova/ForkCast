/// One ingredient line of a recipe (a Dart 3 record).
typedef Ingredient = ({String name, String measure});

/// A meal as the list screens need it: id, name and photo.
class MealSummary {
  const MealSummary({required this.id, required this.name, this.thumbUrl});

  final String id;
  final String name;
  final String? thumbUrl;

  /// The smaller image TheMealDB serves for grids.
  String? get previewUrl => thumbUrl == null ? null : '$thumbUrl/preview';

  @override
  bool operator ==(Object other) =>
      other is MealSummary &&
      other.id == id &&
      other.name == name &&
      other.thumbUrl == thumbUrl;

  @override
  int get hashCode => Object.hash(id, name, thumbUrl);
}

/// A full recipe.
class Meal extends MealSummary {
  const Meal({
    required super.id,
    required super.name,
    super.thumbUrl,
    this.category,
    this.area,
    this.instructions,
    this.ingredients = const [],
  });

  final String? category;
  final String? area;
  final String? instructions;
  final List<Ingredient> ingredients;

  /// False when only the summary (from `filter.php`) is stored so far.
  bool get hasDetails => instructions != null && instructions!.isNotEmpty;

  /// Instructions split into steps by line breaks, empty lines removed.
  List<String> get steps => (instructions ?? '')
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

/// One ingredient a user can search by.
class IngredientOption {
  const IngredientOption({required this.name, this.thumbUrl});

  final String name;
  final String? thumbUrl;

  /// TheMealDB's small ingredient picture.
  String get smallImageUrl =>
      'https://www.themealdb.com/images/ingredients/'
      '${Uri.encodeComponent(name.toLowerCase())}-small.png';
}
