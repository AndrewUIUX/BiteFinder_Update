import 'package:flutter/material.dart';
import 'package:bitefinder/service/favorites_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> favoriteMeals = [];
  Set<String> favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  String _mealId(Map<String, dynamic> meal) {
    return (meal['idMeal'] ?? meal['strMeal'] ?? '').toString();
  }

  Future<void> _loadFavorites() async {
    final loaded = await FavoritesService.loadFavorites();
    if (!mounted) return;
    setState(() {
      favoriteMeals = loaded;
      favoriteIds = FavoritesService.idsFrom(loaded);
    });
  }

  Future<void> _toggleFavorite(Map<String, dynamic> meal) async {
    final id = _mealId(meal);
    final already = favoriteIds.contains(id);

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

  void _showMealDetails(Map<String, dynamic> meal) {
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
                        (meal['strMealThumb'] ?? '').toString(),
                        width: double.infinity,
                        height: 220,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      (meal['strMeal'] ?? 'Meal').toString(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if ((meal['strCategory'] ?? '').toString().isNotEmpty)
                          Chip(label: Text((meal['strCategory']).toString())),
                        const SizedBox(width: 8),
                        if ((meal['strArea'] ?? '').toString().isNotEmpty)
                          Chip(label: Text((meal['strArea']).toString())),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            _toggleFavorite(meal);
                            Navigator.of(context).pop();
                          },
                          icon: Icon(
                            favoriteIds.contains(_mealId(meal))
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
                    Text(
                      (meal['strInstructions'] ?? 'No instructions available.')
                          .toString(),
                    ),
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
              ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.favorite_border,
                      size: 48,
                      color: Colors.black45,
                    ),
                    SizedBox(height: 8),
                    Text('No favorites yet.'),
                  ],
                ),
              )
              : ListView.builder(
                itemCount: favoriteMeals.length,
                itemBuilder: (context, index) {
                  final meal = favoriteMeals[index];
                  return _FavoriteMealCard(
                    meal: meal,
                    isFavorite: favoriteIds.contains(_mealId(meal)),
                    onFavorite: () => _toggleFavorite(meal),
                    onTap: () => _showMealDetails(meal),
                  );
                },
              ),
    );
  }
}

// --- Small private widget for favorite list items ---
class _FavoriteMealCard extends StatelessWidget {
  final Map<String, dynamic> meal;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const _FavoriteMealCard({
    required this.meal,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            (meal['strMealThumb'] ?? '').toString(),
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder:
                (_, __, ___) => Container(
                  width: 64,
                  height: 64,
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image),
                ),
          ),
        ),
        title: Text((meal['strMeal'] ?? 'Meal').toString()),
        subtitle: Text((meal['strCategory'] ?? '').toString()),
        trailing: IconButton(
          icon: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: Colors.redAccent,
          ),
          onPressed: onFavorite,
        ),
        onTap: onTap,
      ),
    );
  }
}
