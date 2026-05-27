import 'package:bitefinder/models/meal.dart';
import 'package:bitefinder/service/api_call.dart';
import 'package:bitefinder/service/favorites_service.dart';
import 'package:bitefinder/widgets/meal_empty_state.dart';
import 'package:bitefinder/widgets/meal_grid_card.dart';
import 'package:flutter/material.dart';

class CategoryMealsScreen extends StatefulWidget {
  const CategoryMealsScreen({
    required this.categoryName,
    this.categoryThumb,
    super.key,
  });

  final String categoryName;
  final String? categoryThumb;

  @override
  State<CategoryMealsScreen> createState() => _CategoryMealsScreenState();
}

class _CategoryMealsScreenState extends State<CategoryMealsScreen> {
  final ApiCall apiService = ApiCall();
  final TextEditingController searchController = TextEditingController();

  bool isLoading = true;
  List<Meal> allMeals = [];
  List<Meal> filteredMeals = [];

  /// Stored favorite meals (full objects) and their ids
  List<Meal> favoriteMeals = [];
  Set<String> favoriteMealIds = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadMeals();
    searchController.addListener(_applySearchFilter);
  }

  @override
  void dispose() {
    searchController.removeListener(_applySearchFilter);
    searchController.dispose();
    super.dispose();
  }

  /// LOAD FAVORITES
  Future<void> _loadFavorites() async {
    final loaded = await FavoritesService.loadFavorites(apiService: apiService);
    if (!mounted) return;
    setState(() {
      favoriteMeals = loaded;
      favoriteMealIds = FavoritesService.idsFrom(loaded);
    });
  }

  /// TOGGLE FAVORITE
  Future<void> _toggleFavorite(Meal meal) async {
    final already = favoriteMealIds.contains(meal.id);

    final updated = await FavoritesService.toggleFavorite(
      meal,
      apiService: apiService,
    );

    if (!mounted) return;
    setState(() {
      favoriteMeals = updated;
      favoriteMealIds = FavoritesService.idsFrom(updated);
    });

    if (already) {
      _showSnack('Removed from favorites');
    } else {
      _showSnack('Added to favorites');
    }
  }

  /// LOAD MEALS
  Future<void> _loadMeals() async {
    setState(() => isLoading = true);

    try {
      final meals = await apiService.getMealsByCategory(widget.categoryName);

      if (!mounted) return;

      setState(() {
        allMeals = meals.map(Meal.fromMap).toList();
        filteredMeals = allMeals;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => isLoading = false);
      _showSnack('Failed to load category meals.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// SEARCH FILTER
  void _applySearchFilter() {
    final query = searchController.text.toLowerCase().trim();

    if (query.isEmpty) {
      setState(() {
        filteredMeals = List<Meal>.from(allMeals);
      });
      return;
    }

    setState(() {
      filteredMeals =
          allMeals.where((meal) {
            return meal.name.toLowerCase().contains(query);
          }).toList();
    });
  }

  /// MEAL TAP → LOAD DETAILS
  Future<void> _onMealTap(Meal meal) async {
    final mealId = meal.id;
    if (mealId.isEmpty) return;

    try {
      final detailedMeal = await apiService.getMealById(mealId);

      if (!mounted) return;

      _showMealDetailSheet(Meal.fromMap(detailedMeal));
    } catch (_) {
      if (!mounted) return;

      _showSnack('Failed to load meal details.');
    }
  }

  /// MEAL DETAIL MODAL
  void _showMealDetailSheet(Meal meal) {
    showModalBottomSheet(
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
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      meal.thumbnail,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    meal.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(meal.instructionsOrPlaceholder),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 4 : (width >= 620 ? 3 : 2);

    return Scaffold(
      appBar: AppBar(title: Text(widget.categoryName)),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF8F0), Color(0xFFFFFFFF)],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade100,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child:
                            (widget.categoryThumb ?? '').isEmpty
                                ? const Icon(Icons.fastfood)
                                : Image.network(
                                  widget.categoryThumb!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(Icons.fastfood);
                                  },
                                ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.categoryName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Browse and tap a meal to see ingredients',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Search in ${widget.categoryName}',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE85D04)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadMeals,
                child:
                    isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : filteredMeals.isEmpty
                        ? const MealEmptyState(
                          icon: Icons.search_off,
                          message: 'No meals found.',
                        )
                        : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredMeals.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                          itemBuilder: (context, index) {
                            final meal = filteredMeals[index];
                            final isFav = favoriteMealIds.contains(meal.id);

                            return MealGridCard(
                              meal: meal,
                              isFavorite: isFav,
                              onFavorite: () => _toggleFavorite(meal),
                              onTap: () => _onMealTap(meal),
                            );
                          },
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
