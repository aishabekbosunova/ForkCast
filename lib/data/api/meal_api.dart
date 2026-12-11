import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'dto/responses.dart';

part 'meal_api.g.dart';

/// TheMealDB REST API, free tier.
///
/// `1` in the base URL is TheMealDB's public test key, published in its
/// documentation for development and education. It is not a secret.
@RestApi(baseUrl: MealApi.baseUrl)
abstract class MealApi {
  factory MealApi(Dio dio, {String? baseUrl}) = _MealApi;

  static const baseUrl = 'https://www.themealdb.com/api/json/v1/1/';

  /// A random meal with full data (meal of the day).
  @GET('random.php')
  Future<MealsResponse> random();

  @GET('categories.php')
  Future<CategoriesResponse> categories();

  /// `list.php?a=list`: all cuisines.
  @GET('list.php')
  Future<AreasResponse> areas({@Query('a') String list = 'list'});

  /// `list.php?i=list`: all ingredients.
  @GET('list.php')
  Future<IngredientsResponse> ingredients({@Query('i') String list = 'list'});

  /// Meals of a category, summary only (id, name, photo).
  @GET('filter.php')
  Future<MealSummariesResponse> filterByCategory(@Query('c') String category);

  /// Meals of a cuisine, summary only.
  @GET('filter.php')
  Future<MealSummariesResponse> filterByArea(@Query('a') String area);

  /// Meals with one ingredient (spaces replaced by `_`), summary only.
  @GET('filter.php')
  Future<MealSummariesResponse> filterByIngredient(
    @Query('i') String ingredient,
  );

  /// Search by name, full data.
  @GET('search.php')
  Future<MealsResponse> searchByName(@Query('s') String query);

  /// Full recipe by id.
  @GET('lookup.php')
  Future<MealsResponse> lookup(@Query('i') String id);
}
