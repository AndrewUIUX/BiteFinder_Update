import 'dart:convert';

import 'package:http/http.dart' as http;

/// Simple API helper for TheMealDB.
/// Keeps the same public methods but with a clearer, compact structure.
class ApiCall {
  static const String _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  final http.Client _client;

  ApiCall({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> _fetchJson(String path) async {
    final uri = Uri.parse('$_baseUrl/$path');
    final res = await _client.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Request failed: $uri (status ${res.statusCode})');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  List<Map<String, dynamic>> _listFrom(Map<String, dynamic> data, String key) {
    final items = data[key] as List<dynamic>?;
    if (items == null) return [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> randomMeal() async {
    final data = await _fetchJson('random.php');
    final meals = _listFrom(data, 'meals');
    if (meals.isEmpty) throw Exception('No random meal returned');
    return meals.first;
  }

  Future<List<Map<String, dynamic>>> getRandomMeals({int count = 5}) async {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < count; i++) {
      out.add(await randomMeal());
    }
    return out;
  }

  Future<List<Map<String, dynamic>>> searchMeals(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final data = await _fetchJson(
      'search.php?s=${Uri.encodeQueryComponent(q)}',
    );
    return _listFrom(data, 'meals');
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final data = await _fetchJson('categories.php');
    return _listFrom(data, 'categories');
  }

  Future<List<Map<String, dynamic>>> getMealsByCategory(String category) async {
    final data = await _fetchJson(
      'filter.php?c=${Uri.encodeQueryComponent(category)}',
    );
    return _listFrom(data, 'meals');
  }

  Future<Map<String, dynamic>> getMealById(String mealId) async {
    final data = await _fetchJson(
      'lookup.php?i=${Uri.encodeQueryComponent(mealId)}',
    );
    final meals = _listFrom(data, 'meals');
    if (meals.isEmpty) throw Exception('Meal not found: $mealId');
    return meals.first;
  }
}
