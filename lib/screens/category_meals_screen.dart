import 'package:bitefinder/service/api_call.dart';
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
  List<Map<String, dynamic>> allMeals = [];
  List<Map<String, dynamic>> filteredMeals = [];

  @override
  void initState() {
    super.initState();
    _loadMeals();
    searchController.addListener(_applySearchFilter);
  }

  @override
  void dispose() {
    searchController.removeListener(_applySearchFilter);
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMeals() async {
    setState(() => isLoading = true);

    try {
      final meals = await apiService.getMealsByCategory(widget.categoryName);
      if (!mounted) {
        return;
      }

      setState(() {
        allMeals = meals;
        filteredMeals = meals;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load category meals.')),
      );
    }
  }

  void _applySearchFilter() {
    final query = searchController.text.toLowerCase().trim();
    if (query.isEmpty) {
      setState(() {
        filteredMeals = List<Map<String, dynamic>>.from(allMeals);
      });
      return;
    }

    setState(() {
      filteredMeals =
          allMeals.where((meal) {
            final mealName = (meal['strMeal'] ?? '').toString().toLowerCase();
            return mealName.contains(query);
          }).toList();
    });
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
      return const [Text('No ingredients available.')];
    }

    return chips;
  }

  void _showMealDetailSheet(Map<String, dynamic> meal) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          maxChildSize: 0.95,
          expand: false,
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
                      height: 210,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 210,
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
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if ((meal['strCategory'] ?? '').toString().isNotEmpty)
                        Chip(label: Text((meal['strCategory']).toString())),
                      if ((meal['strArea'] ?? '').toString().isNotEmpty)
                        Chip(label: Text((meal['strArea']).toString())),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ingredients',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (meal['strInstructions'] ?? 'No instructions available.')
                        .toString(),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _onMealTap(Map<String, dynamic> meal) async {
    final mealId = (meal['idMeal'] ?? '').toString();
    if (mealId.isEmpty) {
      return;
    }

    try {
      final detailedMeal = await apiService.getMealById(mealId);
      if (!mounted) {
        return;
      }
      _showMealDetailSheet(detailedMeal);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load meal ingredients.')),
      );
    }
  }

  Widget _buildMealGridCard(Map<String, dynamic> meal) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _onMealTap(meal),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: Image.network(
                  (meal['strMealThumb'] ?? '').toString(),
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey.shade200,
                      child: const Center(child: Icon(Icons.broken_image)),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                (meal['strMeal'] ?? 'Meal').toString(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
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
                        ? ListView(
                          children: const [
                            SizedBox(height: 140),
                            Center(
                              child: Text('No meals found in this category.'),
                            ),
                          ],
                        )
                        : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
                            return _buildMealGridCard(meal);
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
