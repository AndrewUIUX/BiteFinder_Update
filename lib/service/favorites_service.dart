import 'dart:convert';

import 'package:bitefinder/models/meal.dart';
import 'package:bitefinder/service/api_call.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _kKey = 'favorite_meals_v1';

  static String _mealId(Meal meal) {
    return meal.id;
  }

  static Future<List<Meal>> loadFavorites({ApiCall? apiService}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kKey) ?? [];
    final out = <Meal>[];
    var didUpdate = false;
    for (final s in raw) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        final meal = Meal.fromMap(m);
        if (apiService != null && !meal.hasDetails && meal.id.isNotEmpty) {
          try {
            final detailed = await apiService.getMealById(meal.id);
            out.add(Meal.fromMap(detailed));
            didUpdate = true;
          } catch (_) {
            out.add(meal);
          }
        } else {
          out.add(meal);
        }
      } catch (_) {}
    }

    if (didUpdate) {
      await saveFavorites(out);
    }
    return out;
  }

  static Future<void> saveFavorites(List<Meal> meals) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = meals.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_kKey, payload);
  }

  static Future<List<Meal>> toggleFavorite(
    Meal meal, {
    ApiCall? apiService,
  }) async {
    final id = _mealId(meal);
    final current = await loadFavorites(apiService: apiService);
    final exists = current.any((m) => _mealId(m) == id);

    if (exists) {
      current.removeWhere((m) => _mealId(m) == id);
      await saveFavorites(current);
      return current;
    }

    var toSave = meal;
    if (!meal.hasDetails && apiService != null) {
      try {
        final detailed = await apiService.getMealById(id);
        toSave = Meal.fromMap(detailed);
      } catch (_) {}
    }

    current.insert(0, toSave);
    await saveFavorites(current);
    return current;
  }

  static Set<String> idsFrom(List<Meal> meals) {
    return meals.map(_mealId).toSet();
  }
}
