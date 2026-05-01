import 'dart:convert';

import 'package:bitefinder/service/api_call.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _kKey = 'favorite_meals_v1';

  static String _mealId(Map<String, dynamic> meal) {
    return (meal['idMeal'] ?? meal['strMeal'] ?? '').toString();
  }

  /// Load all favorite meal objects from SharedPreferences.
  static Future<List<Map<String, dynamic>>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kKey) ?? [];
    final out = <Map<String, dynamic>>[];
    for (final s in raw) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        out.add(Map<String, dynamic>.from(m));
      } catch (_) {
        // ignore malformed entries
      }
    }
    return out;
  }

  /// Save full favorite objects list.
  static Future<void> saveFavorites(List<Map<String, dynamic>> meals) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = meals.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList(_kKey, payload);
  }

  /// Toggle favorite for a meal. If the meal lacks instructions and an ApiCall
  /// is provided, the service will attempt to fetch the detailed meal
  /// (including `strInstructions`) before saving.
  /// Returns the updated favorites list.
  static Future<List<Map<String, dynamic>>> toggleFavorite(
    Map<String, dynamic> meal, {
    ApiCall? apiService,
  }) async {
    final id = _mealId(meal);
    final current = await loadFavorites();
    final exists = current.any((m) => _mealId(m) == id);

    if (exists) {
      current.removeWhere((m) => _mealId(m) == id);
      await saveFavorites(current);
      return current;
    }

    var toSave = Map<String, dynamic>.from(meal);
    final hasInstructions =
        (toSave['strInstructions'] ?? '').toString().trim().isNotEmpty;
    if (!hasInstructions && apiService != null) {
      try {
        final detailed = await apiService.getMealById(id);
        toSave = Map<String, dynamic>.from(detailed);
      } catch (_) {
        // ignore fetch errors and save the provided data
      }
    }

    current.insert(0, toSave);
    await saveFavorites(current);
    return current;
  }

  static Set<String> idsFrom(List<Map<String, dynamic>> meals) {
    return meals.map(_mealId).toSet();
  }
}
