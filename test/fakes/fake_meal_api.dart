import 'package:forkcast/data/api/dto/responses.dart';
import 'package:forkcast/data/api/meal_api.dart';

import 'fixtures.dart';

/// A hand-written MealApi that answers from the saved fixtures instead of the
/// network. Counts calls, and can be told to fail.
class FakeMealApi implements MealApi {
  final calls = <String>[];

  /// When set, every call throws this error.
  Object? error;

  Future<T> _answer<T>(String call, T Function() build) async {
    calls.add(call);
    final error = this.error;
    if (error != null) throw error;
    return build();
  }

  @override
  Future<MealsResponse> random() =>
      _answer('random', () => MealsResponse.fromJson(fixture('random')));

  @override
  Future<CategoriesResponse> categories() => _answer(
    'categories',
    () => CategoriesResponse.fromJson(fixture('categories')),
  );

  @override
  Future<AreasResponse> areas({String list = 'list'}) =>
      _answer('areas', () => AreasResponse.fromJson(fixture('areas')));

  @override
  Future<IngredientsResponse> ingredients({String list = 'list'}) => _answer(
    'ingredients',
    () => IngredientsResponse.fromJson(fixture('ingredients')),
  );

  @override
  Future<MealSummariesResponse> filterByCategory(String category) => _answer(
    'filterByCategory:$category',
    () => MealSummariesResponse.fromJson(
      fixture(switch (category) {
        'Beef' => 'filter_category_beef',
        'Chicken' => 'filter_category_chicken',
        _ => 'search_nothing',
      }),
    ),
  );

  @override
  Future<MealSummariesResponse> filterByArea(String area) => _answer(
    'filterByArea:$area',
    () => MealSummariesResponse.fromJson(
      fixture(area == 'Canadian' ? 'filter_area_canadian' : 'search_nothing'),
    ),
  );

  @override
  Future<MealSummariesResponse> filterByIngredient(String ingredient) =>
      _answer(
        'filterByIngredient:$ingredient',
        () => MealSummariesResponse.fromJson(
          fixture('filter_ingredient_chicken_breast'),
        ),
      );

  @override
  Future<MealsResponse> searchByName(String query) => _answer(
    'searchByName:$query',
    () => MealsResponse.fromJson(
      fixture(query == 'chicken' ? 'search_chicken' : 'search_nothing'),
    ),
  );

  @override
  Future<MealsResponse> lookup(String id) => _answer(
    'lookup:$id',
    () => MealsResponse.fromJson(
      fixture(id == '52772' ? 'lookup_52772' : 'lookup_not_found'),
    ),
  );
}
