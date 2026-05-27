import 'dart:async';

import 'package:bitefinder/models/meal.dart';
import 'package:bitefinder/screens/category_meals_screen.dart';
import 'package:bitefinder/screens/favorites_screen.dart';
import 'package:bitefinder/service/api_call.dart';
import 'package:flutter/material.dart';
import 'package:bitefinder/service/favorites_service.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final ApiCall apiService = ApiCall();
  final PageController spotlightController = PageController(
    viewportFraction: 0.84,
  );
  final TextEditingController categorySearchController =
      TextEditingController();

  Timer? spotlightTimer;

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

    final updated = await FavoritesService.toggleFavorite(
      meal,
      apiService: apiService,
    );

    if (!mounted) return;
    setState(() {
      favoriteMeals = updated;
      favoriteIds = FavoritesService.idsFrom(updated);
    });

    if (already) {
      _showSnack('Removed from favorites');
    } else {
      _showSnack('Added to favorites');
    }
  }

  List<Meal> spotlightMeals = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> filteredCategories = [];
  int spotlightIndex = 0;
  bool isSpotlightLoading = true;
  bool isCategoriesLoading = true;

  // Favorites storage (full meal objects)
  List<Meal> favoriteMeals = [];
  Set<String> favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadDashboardData();
    categorySearchController.addListener(_applyCategoryFilter);
  }

  @override
  void dispose() {
    spotlightTimer?.cancel();
    spotlightController.dispose();
    categorySearchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    await Future.wait([_loadSpotlightMeals(), _loadCategories()]);
  }

  Future<void> _loadSpotlightMeals() async {
    setState(() => isSpotlightLoading = true);

    try {
      final meals = await apiService.getRandomMeals(count: 6);
      if (!mounted) {
        return;
      }

      setState(() {
        spotlightMeals = meals.map(Meal.fromMap).toList();
        spotlightIndex = 0;
        isSpotlightLoading = false;
      });
      _startSpotlightTimer();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => isSpotlightLoading = false);
      _showSnack('Failed to load random spotlight foods.');
    }
  }

  Future<void> _loadCategories() async {
    setState(() => isCategoriesLoading = true);

    try {
      final categoryData = await apiService.getCategories();
      if (!mounted) {
        return;
      }

      final query = categorySearchController.text.trim().toLowerCase();
      setState(() {
        categories = categoryData;
        filteredCategories =
            query.isEmpty
                ? List<Map<String, dynamic>>.from(categoryData)
                : categoryData.where((category) {
                  final name = (category['strCategory'] ?? '').toString();
                  return name.toLowerCase().contains(query);
                }).toList();
        isCategoriesLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => isCategoriesLoading = false);
      _showSnack('Failed to load categories.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _applyCategoryFilter() {
    final query = categorySearchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() {
        filteredCategories = List<Map<String, dynamic>>.from(categories);
      });
      return;
    }

    setState(() {
      filteredCategories =
          categories.where((category) {
            final name = (category['strCategory'] ?? '').toString();
            return name.toLowerCase().contains(query);
          }).toList();
    });
  }

  void _startSpotlightTimer() {
    spotlightTimer?.cancel();

    if (spotlightMeals.length < 2) {
      return;
    }

    spotlightTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || spotlightMeals.isEmpty) {
        return;
      }

      final nextIndex = (spotlightIndex + 1) % spotlightMeals.length;
      if (!spotlightController.hasClients) {
        setState(() => spotlightIndex = nextIndex);
        return;
      }

      spotlightController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  void _openCategory(Map<String, dynamic> category) {
    final categoryName = (category['strCategory'] ?? '').toString();
    if (categoryName.isEmpty) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => CategoryMealsScreen(
              categoryName: categoryName,
              categoryThumb: (category['strCategoryThumb'] ?? '').toString(),
            ),
      ),
    );
  }

  Widget _buildSpotlightCard(Meal meal) {
    return _SpotlightCard(
      meal: meal,
      isFavorite: favoriteIds.contains(meal.id),
      onFavorite: () async => await _toggleFavorite(meal),
      onTap: () {
        final categoryName = meal.category;
        if (categoryName.isEmpty) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CategoryMealsScreen(categoryName: categoryName),
          ),
        );
      },
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    return _CategoryCard(
      category: category,
      onTap: () => _openCategory(category),
    );
  }

  Widget _buildHeroBanner() {
    return const _HeroBanner();
  }

  Widget _buildSpotlightHeader() {
    return _SpotlightHeader(onShuffle: _loadSpotlightMeals);
  }

  Widget _buildSpotlightContent() {
    if (isSpotlightLoading) {
      return const SizedBox(
        height: 230,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (spotlightMeals.isEmpty) {
      return const SizedBox(
        height: 230,
        child: Center(child: Text('No random foods available.')),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 230,
          child: PageView.builder(
            controller: spotlightController,
            itemCount: spotlightMeals.length,
            onPageChanged: (index) {
              setState(() => spotlightIndex = index);
            },
            itemBuilder: (context, index) {
              final meal = spotlightMeals[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _buildSpotlightCard(meal),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: List.generate(spotlightMeals.length, (index) {
            final isActive = spotlightIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: isActive ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color:
                    isActive
                        ? const Color(0xFFE85D04)
                        : const Color(0xFFDEBDA9),
                borderRadius: BorderRadius.circular(999),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCategoriesContent(int categoryGridCount) {
    if (isCategoriesLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: Text('No categories found.')),
      );
    }

    if (filteredCategories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: Text('No matching categories.')),
      );
    }

    return GridView.builder(
      itemCount: filteredCategories.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: categoryGridCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.84,
      ),
      itemBuilder: (context, index) {
        final category = filteredCategories[index];
        return _buildCategoryCard(category);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final categoryGridCount =
        width >= 1200
            ? 4
            : width >= 760
            ? 3
            : 2;

    return Scaffold(
      appBar: AppBar(title: const Text('BiteFinder')),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFE85D04), Color(0xFFF48C06)],
                ),
              ),
              child: const Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'BiteFinder',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.favorite),
              title: const Text('Favorites'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                );
              },
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFAF5), Color(0xFFFFF1E5)],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadDashboardData,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeroBanner(),
                const SizedBox(height: 20),
                _buildSpotlightHeader(),
                Text(
                  'Cards change automatically every 5 seconds.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
                _buildSpotlightContent(),
                const SizedBox(height: 20),
                const Text(
                  'Food Categories',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pick any category to view foods in a grid, search inside it, and see ingredients on tap.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categorySearchController,
                  decoration: InputDecoration(
                    hintText: 'Search categories',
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
                const SizedBox(height: 12),
                _buildCategoriesContent(categoryGridCount),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --------- Small private widgets for clarity ---------

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE85D04), Color(0xFFF48C06)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BiteFinder',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Smart food decisions in seconds',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _SpotlightHeader extends StatelessWidget {
  final VoidCallback onShuffle;
  const _SpotlightHeader({required this.onShuffle, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Random Meals',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        TextButton.icon(
          onPressed: onShuffle,
          icon: const Icon(Icons.refresh),
          label: const Text('Shuffle'),
        ),
      ],
    );
  }
}

class _SpotlightCard extends StatelessWidget {
  final Meal meal;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const _SpotlightCard({
    required this.meal,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final categoryLabel = meal.category.isEmpty ? 'Unknown' : meal.category;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                meal.thumbnail,
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) => Container(
                      color: Colors.grey.shade200,
                      child: const Center(child: Icon(Icons.broken_image)),
                    ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xB0000000), Color(0x1A000000)],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: onFavorite,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red : Colors.grey,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Category: $categoryLabel',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final Map<String, dynamic> category;
  final VoidCallback onTap;
  const _CategoryCard({required this.category, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final name = (category['strCategory'] ?? '').toString();
    final thumb = (category['strCategoryThumb'] ?? '').toString();
    final description = (category['strCategoryDescription'] ?? '').toString();

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    thumb,
                    fit: BoxFit.cover,
                    errorBuilder:
                        (context, error, stackTrace) => Container(
                          color: Colors.grey.shade200,
                          child: const Center(child: Icon(Icons.fastfood)),
                        ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0x8A000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade700, height: 1.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
