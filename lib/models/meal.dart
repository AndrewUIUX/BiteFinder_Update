class MealIngredient {
  final String ingredient;
  final String measure;

  const MealIngredient({required this.ingredient, required this.measure});

  String get label =>
      [measure, ingredient].where((value) => value.isNotEmpty).join(' ');
}

class Meal {
  final Map<String, dynamic> _data;

  const Meal._(this._data);

  factory Meal.fromMap(Map<String, dynamic> map) {
    return Meal._(Map<String, dynamic>.from(map));
  }

  Map<String, dynamic> toMap() {
    return Map<String, dynamic>.from(_data);
  }

  String get id => (_data['idMeal'] ?? _data['strMeal'] ?? '').toString();

  String get name => (_data['strMeal'] ?? 'Meal').toString();

  String get thumbnail => (_data['strMealThumb'] ?? '').toString();

  String get category => (_data['strCategory'] ?? '').toString();

  String get area => (_data['strArea'] ?? '').toString();

  String get instructions => (_data['strInstructions'] ?? '').toString();

  String get instructionsOrPlaceholder =>
      instructions.trim().isEmpty ? 'No instructions available.' : instructions;

  String get description => (_data['strCategoryDescription'] ?? '').toString();

  List<MealIngredient> get ingredients {
    final items = <MealIngredient>[];
    for (var index = 1; index <= 20; index++) {
      final ingredient = (_data['strIngredient$index'] ?? '').toString().trim();
      if (ingredient.isEmpty) {
        continue;
      }

      final measure = (_data['strMeasure$index'] ?? '').toString().trim();
      items.add(MealIngredient(ingredient: ingredient, measure: measure));
    }
    return items;
  }

  bool get hasInstructions => instructions.trim().isNotEmpty;

  bool get hasCategory => category.trim().isNotEmpty;

  bool get hasArea => area.trim().isNotEmpty;

  bool get hasDetails => hasInstructions && (hasCategory || hasArea);
}
