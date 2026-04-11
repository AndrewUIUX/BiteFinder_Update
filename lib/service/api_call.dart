import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiCall {
  final url = "https://www.themealdb.com/api/json/v1/1";

  List<Map<String, dynamic>> _parseMealsList(Map<String, dynamic> data) {
    final meals = data['meals'] as List<dynamic>?;
    if (meals == null) {
      return [];
    }

    return meals.map((meal) => Map<String, dynamic>.from(meal as Map)).toList();
  }

  Future<Map<String, dynamic>> _getJson(String endpoint) async {
    final response = await http.get(Uri.parse("$url/$endpoint"));
    if (response.statusCode != 200) {
      throw Exception("Request failed for $endpoint");
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Returns a single meal as a map (the first item from the `meals` array).
  Future<Map<String, dynamic>> randomMeal() async {
    final data = await _getJson("random.php");
    final meals = _parseMealsList(data);

    if (meals.isEmpty) {
      throw Exception("No meals found in response");
    }

    return meals.first;
  }

  /// Returns a list of meals from a query string.
  Future<List<Map<String, dynamic>>> searchMeals(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      return [];
    }

    final data = await _getJson(
      "search.php?s=${Uri.encodeQueryComponent(trimmedQuery)}",
    );
    return _parseMealsList(data);
  }

  /// Returns all available categories.
  Future<List<Map<String, dynamic>>> getCategories() async {
    final data = await _getJson("categories.php");
    final categories = data['categories'] as List<dynamic>?;

    if (categories == null) {
      return [];
    }

    return categories
        .map((category) => Map<String, dynamic>.from(category as Map))
        .toList();
  }

  /// Returns meals under the provided category.
  Future<List<Map<String, dynamic>>> getMealsByCategory(String category) async {
    final data = await _getJson(
      "filter.php?c=${Uri.encodeQueryComponent(category)}",
    );
    return _parseMealsList(data);
  }

  /// Returns detailed meal data by meal ID.
  Future<Map<String, dynamic>> getMealById(String mealId) async {
    final data = await _getJson(
      "lookup.php?i=${Uri.encodeQueryComponent(mealId)}",
    );
    final meals = _parseMealsList(data);
    if (meals.isEmpty) {
      throw Exception("Meal not found");
    }

    return meals.first;
  }

  /// Returns multiple random meals.
  Future<List<Map<String, dynamic>>> getRandomMeals({int count = 5}) async {
    final randomMeals = <Map<String, dynamic>>[];
    for (var i = 0; i < count; i++) {
      randomMeals.add(await randomMeal());
    }

    return randomMeals;
  }
}
