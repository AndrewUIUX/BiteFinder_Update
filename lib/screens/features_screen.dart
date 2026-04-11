import 'dart:convert';

import 'package:bitefinder/service/api_call.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _FeatureTab { search, favorites }

class FeaturesScreen extends StatefulWidget {
  const FeaturesScreen({super.key});

  @override
  State<FeaturesScreen> createState() => _FeaturesScreenState();
}

class _FeaturesScreenState extends State<FeaturesScreen> {
  static const String _favoriteMealsStorageKey = 'favorite_meals_v1';

  final ApiCall apiService = ApiCall();
  final TextEditingController searchController = TextEditingController();

  _FeatureTab currentTab = _FeatureTab.search;
  bool isSearching = false;
  List<Map<String, dynamic>> searchResults = [];
  List<Map<String, dynamic>> favoriteMeals = [];
  Set<String> favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _mealId(Map<String, dynamic> meal) {
    return (meal['idMeal'] ?? meal['strMeal'] ?? '').toString();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_favoriteMealsStorageKey) ?? [];
    final loadedMeals = <Map<String, dynamic>>[];

    for (final item in rawList) {
      try {
        final decoded = jsonDecode(item) as Map<String, dynamic>;
        loadedMeals.add(Map<String, dynamic>.from(decoded));
      } catch (_) {
        // Ignore malformed favorite entries to keep the app resilient.
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      favoriteMeals = loadedMeals;
      favoriteIds = loadedMeals.map(_mealId).toSet();
    });
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = favoriteMeals.map((meal) => jsonEncode(meal)).toList();
    await prefs.setStringList(_favoriteMealsStorageKey, payload);
  }

  Future<void> _searchMeals() async {
    final query = searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        searchResults = [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Type a meal name to search.')),
      );
      return;
    }

    setState(() => isSearching = true);

    try {
      final results = await apiService.searchMeals(query);
      if (!mounted) {
        return;
      }
      setState(() {
        searchResults = results;
        isSearching = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => isSearching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Search failed. Please try again.')),
      );
    }
  }

  Future<void> _toggleFavorite(Map<String, dynamic> meal) async {
    final mealId = _mealId(meal);
    final alreadyFavorite = favoriteIds.contains(mealId);

    setState(() {
      if (alreadyFavorite) {
        favoriteIds.remove(mealId);
        favoriteMeals.removeWhere((item) => _mealId(item) == mealId);
      } else {
        favoriteIds.add(mealId);
        favoriteMeals.insert(0, Map<String, dynamic>.from(meal));
      }
    });

    await _saveFavorites();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          alreadyFavorite ? 'Removed from favorites' : 'Added to favorites',
        ),
      ),
    );
  }

  List<Widget> _buildIngredientChips(Map<String, dynamic> meal) {
    final chips = <Widget>[];
    for (var i = 1; i <= 20; i++) {
      final ingredient = (meal['strIngredient$i'] ?? '').toString().trim();
      if (ingredient.isEmpty) {
        continue;
      }
      final measure = (meal['strMeasure$i'] ?? '').toString().trim();
      chips.add(
        Chip(
          backgroundColor: const Color(0xFFFFF1E5),
          label: Text('$measure $ingredient'.trim()),
        ),
      );
    }

    if (chips.isEmpty) {
      return const [Text('No ingredients listed.')];
    }
    return chips;
  }

  void _showMealDetails(Map<String, dynamic> meal) {
    final isFavorite = favoriteIds.contains(_mealId(meal));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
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
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      (meal['strMealThumb'] ?? '').toString(),
                      width: double.infinity,
                      height: 220,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 220,
                          color: Colors.grey.shade200,
                          child: const Center(child: Icon(Icons.broken_image)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    (meal['strMeal'] ?? 'Meal').toString(),
                    style: const TextStyle(
                      fontSize: 24,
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
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ingredients',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _buildIngredientChips(meal),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Instructions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (meal['strInstructions'] ?? 'No instructions found.')
                        .toString(),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMealCard(Map<String, dynamic> meal) {
    final isFavorite = favoriteIds.contains(_mealId(meal));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showMealDetails(meal),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  (meal['strMealThumb'] ?? '').toString(),
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 88,
                      height: 88,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.broken_image),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (meal['strMeal'] ?? 'Meal').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(meal['strCategory'] ?? 'Unknown').toString()} • ${(meal['strArea'] ?? 'Unknown').toString()}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (meal['strInstructions'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _toggleFavorite(meal),
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchView() {
    if (isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.search, size: 48, color: Colors.black45),
            SizedBox(height: 8),
            Text('Search meals by name to see recipes.'),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: searchResults.length,
      itemBuilder: (context, index) => _buildMealCard(searchResults[index]),
    );
  }

  Widget _buildFavoritesView() {
    if (favoriteMeals.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.favorite_border, size: 48, color: Colors.black45),
            SizedBox(height: 8),
            Text('No favorites yet. Save meals to see them here.'),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: favoriteMeals.length,
      itemBuilder: (context, index) => _buildMealCard(favoriteMeals[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feature Hub')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF9F3), Color(0xFFFFFFFF)],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: searchController,
                      onSubmitted: (_) => _searchMeals(),
                      decoration: InputDecoration(
                        hintText: 'Search meals or recipes',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE85D04),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _searchMeals,
                        icon: const Icon(Icons.travel_explore),
                        label: const Text('Search Recipes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE85D04),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(
                    selected: currentTab == _FeatureTab.search,
                    label: const Text('Search Results'),
                    onSelected: (_) {
                      setState(() => currentTab = _FeatureTab.search);
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    selected: currentTab == _FeatureTab.favorites,
                    label: Text('Favorites (${favoriteMeals.length})'),
                    onSelected: (_) {
                      setState(() => currentTab = _FeatureTab.favorites);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child:
                      currentTab == _FeatureTab.search
                          ? _buildSearchView()
                          : _buildFavoritesView(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
