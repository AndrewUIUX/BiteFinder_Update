import 'package:bitefinder/models/meal.dart';
import 'package:bitefinder/service/api_call.dart';
import 'package:bitefinder/widgets/meal_empty_state.dart';
import 'package:bitefinder/widgets/meal_list_card.dart';
import 'package:flutter/material.dart';
import 'package:bitefinder/service/favorites_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final ApiCall apiService = ApiCall();
  List<Meal> favoriteMeals = [];
  Set<String> favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final loaded = await FavoritesService.loadFavorites(apiService: apiService);
    if (!mounted) return;
    setState(() {
      favoriteMeals = loaded;
      favoriteIds = FavoritesService.idsFrom(loaded);
    });
  }

  Future<void> _toggleFavorite(Meal meal) async {
    final already = favoriteIds.contains(meal.id);

    final updated = await FavoritesService.toggleFavorite(meal);

    if (!mounted) return;
    setState(() {
      favoriteMeals = updated;
      favoriteIds = FavoritesService.idsFrom(updated);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          already ? 'Removed from favorites' : 'Added to favorites',
        ),
      ),
    );
  }

  void _showMealDetails(Meal meal) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            maxChildSize: 0.96,
            builder: (context, controller) {
              return SingleChildScrollView(
                controller: controller,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        meal.thumbnail,
                        width: double.infinity,
                        height: 220,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      meal.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (meal.category.isNotEmpty)
                          Chip(label: Text(meal.category)),
                        const SizedBox(width: 8),
                        if (meal.area.isNotEmpty) Chip(label: Text(meal.area)),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            _toggleFavorite(meal);
                            Navigator.of(context).pop();
                          },
                          icon: Icon(
                            favoriteIds.contains(meal.id)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Instructions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(meal.instructionsOrPlaceholder),
                    const SizedBox(height: 20),
                  ],
                ),
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body:
          favoriteMeals.isEmpty
              ? const MealEmptyState(
                icon: Icons.favorite_border,
                message: 'No favorites yet.',
              )
              : ListView.builder(
                itemCount: favoriteMeals.length,
                itemBuilder: (context, index) {
                  final meal = favoriteMeals[index];
                  return MealListCard(
                    meal: meal,
                    isFavorite: favoriteIds.contains(meal.id),
                    onFavorite: () => _toggleFavorite(meal),
                    onTap: () => _showMealDetails(meal),
                    showInstructions: false,
                  );
                },
              ),
    );
  }
}
