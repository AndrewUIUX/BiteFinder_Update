import 'dart:async';

import 'package:bitefinder/screens/category_meals_screen.dart';
import 'package:bitefinder/service/api_call.dart';
import 'package:flutter/material.dart';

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

  Timer? spotlightTimer;
  List<Map<String, dynamic>> spotlightMeals = [];
  List<Map<String, dynamic>> categories = [];
  int spotlightIndex = 0;
  bool isSpotlightLoading = true;
  bool isCategoriesLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void dispose() {
    spotlightTimer?.cancel();
    spotlightController.dispose();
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
        spotlightMeals = meals;
        spotlightIndex = 0;
        isSpotlightLoading = false;
      });
      _startSpotlightTimer();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => isSpotlightLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load random spotlight foods.')),
      );
    }
  }

  Future<void> _loadCategories() async {
    setState(() => isCategoriesLoading = true);

    try {
      final categoryData = await apiService.getCategories();
      if (!mounted) {
        return;
      }

      setState(() {
        categories = categoryData;
        isCategoriesLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => isCategoriesLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load categories.')),
      );
    }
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

  Widget _buildSpotlightCard(Map<String, dynamic> meal) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        final categoryName = (meal['strCategory'] ?? '').toString();
        if (categoryName.isEmpty) {
          return;
        }

        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CategoryMealsScreen(categoryName: categoryName),
          ),
        );
      },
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
                (meal['strMealThumb'] ?? '').toString(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey.shade200,
                    child: const Center(child: Icon(Icons.broken_image)),
                  );
                },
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
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (meal['strMeal'] ?? 'Random Meal').toString(),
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
                        'Category: ${(meal['strCategory'] ?? 'Unknown').toString()}',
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

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    final name = (category['strCategory'] ?? '').toString();
    final thumb = (category['strCategoryThumb'] ?? '').toString();
    final description = (category['strCategoryDescription'] ?? '').toString();

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () => _openCategory(category),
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
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade200,
                        child: const Center(child: Icon(Icons.fastfood)),
                      );
                    },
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
                Container(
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
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Live Random Picks',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _loadSpotlightMeals,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Shuffle'),
                    ),
                  ],
                ),
                Text(
                  'Cards change automatically every 5 seconds.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
                if (isSpotlightLoading)
                  const SizedBox(
                    height: 230,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (spotlightMeals.isEmpty)
                  const SizedBox(
                    height: 230,
                    child: Center(child: Text('No random foods available.')),
                  )
                else
                  Column(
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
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
                  ),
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
                if (isCategoriesLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (categories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: Text('No categories found.')),
                  )
                else
                  GridView.builder(
                    itemCount: categories.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: categoryGridCount,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.84,
                    ),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return _buildCategoryCard(category);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
