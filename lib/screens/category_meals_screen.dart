// import 'package:bitefinder/service/api_call.dart';
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';

// class CategoryMealsScreen extends StatefulWidget {
//   const CategoryMealsScreen({
//     required this.categoryName,
//     this.categoryThumb,
//     super.key,
//   });

//   final String categoryName;
//   final String? categoryThumb;

//   @override
//   State<CategoryMealsScreen> createState() => _CategoryMealsScreenState();
// }

// class _CategoryMealsScreenState extends State<CategoryMealsScreen> {
//   final ApiCall apiService = ApiCall();
//   final TextEditingController searchController = TextEditingController();

//   bool isLoading = true;
//   List<Map<String, dynamic>> allMeals = [];
//   List<Map<String, dynamic>> filteredMeals = [];

//   bool isFavorite = false;

//   Set<String> favoriteMealIds = {};

//   @override
//   void initState() {
//     super.initState();
//     _loadFavorites();
//     _loadMeals();
//     searchController.addListener(_applySearchFilter);
//   }

//   @override
//   void dispose() {
//     searchController.removeListener(_applySearchFilter);
//     searchController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadFavorites() async {
//   final prefs = await SharedPreferences.getInstance();
//   final favList = prefs.getStringList('favoriteMeals') ?? [];

//   setState(() {
//     favoriteMealIds = favList.toSet();
//   });
// }

//   Future<void> _toggleFavorite(String mealId) async {
//   final prefs = await SharedPreferences.getInstance();

//   setState(() {
//     if (favoriteMealIds.contains(mealId)) {
//       favoriteMealIds.remove(mealId);
//     } else {
//       favoriteMealIds.add(mealId);
//     }
//   });

//   await prefs.setStringList(
//     'favoriteMeals',
//     favoriteMealIds.toList(),
//   );
// }

//   Future<void> _loadMeals() async {
//     setState(() => isLoading = true);

//     try {
//       final meals = await apiService.getMealsByCategory(widget.categoryName);
//       if (!mounted) {
//         return;
//       }

//       setState(() {
//         allMeals = meals;
//         filteredMeals = meals;
//         isLoading = false;
//       });
//     } catch (_) {
//       if (!mounted) {
//         return;
//       }
//       setState(() => isLoading = false);
//       _showSnack('Failed to load category meals.');
//     }
//   }

//   void _showSnack(String message) {
//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(SnackBar(content: Text(message)));
//   }

//   void _applySearchFilter() {
//     final query = searchController.text.toLowerCase().trim();
//     if (query.isEmpty) {
//       setState(() {
//         filteredMeals = List<Map<String, dynamic>>.from(allMeals);
//       });
//       return;
//     }

//     setState(() {
//       filteredMeals =
//           allMeals.where((meal) {
//             final mealName = (meal['strMeal'] ?? '').toString().toLowerCase();
//             return mealName.contains(query);
//           }).toList();
//     });
//   }

//   List<Widget> _buildIngredientChips(Map<String, dynamic> meal) {
//     final chips = <Widget>[];

//     for (var i = 1; i <= 20; i++) {
//       final ingredient = (meal['strIngredient$i'] ?? '').toString().trim();
//       if (ingredient.isEmpty) {
//         continue;
//       }
//       final measure = (meal['strMeasure$i'] ?? '').toString().trim();
//       chips.add(
//         Chip(
//           backgroundColor: const Color(0xFFFFF1E5),
//           label: Text('$measure $ingredient'.trim()),
//         ),
//       );
//     }

//     if (chips.isEmpty) {
//       return const [Text('No ingredients available.')];
//     }

//     return chips;
//   }

//   void _showMealDetailSheet(Map<String, dynamic> meal) {
//     showModalBottomSheet<void>(
//       context: context,
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
//       ),
//       builder: (context) {
//         return DraggableScrollableSheet(
//           initialChildSize: 0.82,
//           maxChildSize: 0.95,
//           expand: false,
//           builder: (context, controller) {
//             return SingleChildScrollView(
//               controller: controller,
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   ClipRRect(
//                     borderRadius: BorderRadius.circular(16),
//                     child: Image.network(
//                       (meal['strMealThumb'] ?? '').toString(),
//                       width: double.infinity,
//                       height: 210,
//                       fit: BoxFit.cover,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Container(
//                           height: 210,
//                           color: Colors.grey.shade200,
//                           child: const Center(child: Icon(Icons.broken_image)),
//                         );
//                       },
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   Text(
//                     (meal['strMeal'] ?? 'Meal').toString(),
//                     style: const TextStyle(
//                       fontSize: 24,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Wrap(
//                     spacing: 8,
//                     runSpacing: 8,
//                     children: [
//                       if ((meal['strCategory'] ?? '').toString().isNotEmpty)
//                         Chip(label: Text((meal['strCategory']).toString())),
//                       if ((meal['strArea'] ?? '').toString().isNotEmpty)
//                         Chip(label: Text((meal['strArea']).toString())),
//                     ],
//                   ),
//                   const SizedBox(height: 16),
//                   const Text(
//                     'Ingredients',
//                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
//                   ),
//                   const SizedBox(height: 8),
//                   Wrap(
//                     spacing: 8,
//                     runSpacing: 8,
//                     children: _buildIngredientChips(meal),
//                   ),
//                   const SizedBox(height: 16),
//                   const Text(
//                     'Instructions',
//                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     (meal['strInstructions'] ?? 'No instructions available.')
//                         .toString(),
//                   ),
//                   const SizedBox(height: 16),
//                 ],
//               ),
//             );
//           },
//         );
//       },
//     );
//   }

//   Future<void> _onMealTap(Map<String, dynamic> meal) async {
//     final mealId = (meal['idMeal'] ?? '').toString();
//     if (mealId.isEmpty) {
//       return;
//     }

//     try {
//       final detailedMeal = await apiService.getMealById(mealId);
//       if (!mounted) {
//         return;
//       }
//       _showMealDetailSheet(detailedMeal);
//     } catch (_) {
//       if (!mounted) {
//         return;
//       }
//       _showSnack('Failed to load meal ingredients.');
//     }
//   }

//   Widget _buildMealGridCard(Map<String, dynamic> meal) {
//     return InkWell(
//       borderRadius: BorderRadius.circular(18),
//       onTap: () => _onMealTap(meal),
//       child: Ink(
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(18),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.06),
//               blurRadius: 10,
//               offset: const Offset(0, 5),
//             ),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               child: ClipRRect(
//                 borderRadius: const BorderRadius.vertical(
//                   top: Radius.circular(18),
//                 ),
//                 child: Image.network(
//                   (meal['strMealThumb'] ?? '').toString(),
//                   width: double.infinity,
//                   fit: BoxFit.cover,
//                   errorBuilder: (context, error, stackTrace) {
//                     return Container(
//                       color: Colors.grey.shade200,
//                       child: const Center(child: Icon(Icons.broken_image)),
//                     );
//                   },
//                 ),
//               ),
//             ),
//                             Positioned(
//                   top: 8,
//                   right: 8,
//                   child: GestureDetector(
//                     onTap: () {
//                       _toggleFavorite(mealId);
//                     },
//                     child: CircleAvatar(
//                       backgroundColor: Colors.white,
//                       child: Icon(
//                         isFavorite
//                             ? Icons.favorite
//                             : Icons.favorite_border,
//                         color: isFavorite ? Colors.red : Colors.grey,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//             Padding(
//               padding: const EdgeInsets.all(10),
//               child: Text(
//                 (meal['strMeal'] ?? 'Meal').toString(),
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//                 style: const TextStyle(fontWeight: FontWeight.w700),
//               ),
//             ),
//           ],

//       );
//   }

//   Widget _buildHeaderCard() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
//       child: Container(
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(16),
//         ),
//         child: Row(
//           children: [
//             Container(
//               width: 56,
//               height: 56,
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(12),
//                 color: Colors.grey.shade100,
//               ),
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(12),
//                 child:
//                     (widget.categoryThumb ?? '').isEmpty
//                         ? const Icon(Icons.fastfood)
//                         : Image.network(
//                           widget.categoryThumb!,
//                           fit: BoxFit.cover,
//                           errorBuilder: (context, error, stackTrace) {
//                             return const Icon(Icons.fastfood);
//                           },
//                         ),
//               ),
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     widget.categoryName,
//                     style: const TextStyle(
//                       fontSize: 20,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     'Browse and tap a meal to see ingredients',
//                     style: TextStyle(color: Colors.grey.shade700),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSearchField() {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
//       child: TextField(
//         controller: searchController,
//         decoration: InputDecoration(
//           hintText: 'Search in ${widget.categoryName}',
//           prefixIcon: const Icon(Icons.search),
//           filled: true,
//           fillColor: Colors.white,
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: BorderSide(color: Colors.grey.shade300),
//           ),
//           enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: BorderSide(color: Colors.grey.shade300),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: const BorderSide(color: Color(0xFFE85D04)),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildMealsContent(int crossAxisCount) {
//     if (isLoading) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     if (filteredMeals.isEmpty) {
//       return ListView(
//         children: const [
//           SizedBox(height: 140),
//           Center(child: Text('No meals found in this category.')),
//         ],
//       );
//     }

//     return GridView.builder(
//       padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
//       itemCount: filteredMeals.length,
//       gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: crossAxisCount,
//         crossAxisSpacing: 12,
//         mainAxisSpacing: 12,
//         childAspectRatio: 0.72,
//       ),
//       itemBuilder: (context, index) {
//         final meal = filteredMeals[index];
//         return _buildMealGridCard(meal);
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final width = MediaQuery.of(context).size.width;
//     final crossAxisCount = width >= 900 ? 4 : (width >= 620 ? 3 : 2);

//     return Scaffold(
//       appBar: AppBar(title: Text(widget.categoryName)),
//       body: Container(
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [Color(0xFFFFF8F0), Color(0xFFFFFFFF)],
//           ),
//         ),
//         child: Column(
//           children: [
//             _buildHeaderCard(),
//             _buildSearchField(),
//             Expanded(
//               child: RefreshIndicator(
//                 onRefresh: _loadMeals,
//                 child: _buildMealsContent(crossAxisCount),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'dart:convert';

import 'package:bitefinder/service/api_call.dart';
import 'package:bitefinder/service/favorites_service.dart';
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

  /// Stored favorite meals (full objects) and their ids
  List<Map<String, dynamic>> favoriteMeals = [];
  Set<String> favoriteMealIds = {};

  String _mealId(Map<String, dynamic> meal) {
    return (meal['idMeal'] ?? meal['strMeal'] ?? '').toString();
  }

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
    final loaded = await FavoritesService.loadFavorites();
    if (!mounted) return;
    setState(() {
      favoriteMeals = loaded;
      favoriteMealIds = FavoritesService.idsFrom(loaded);
    });
  }

  /// TOGGLE FAVORITE
  Future<void> _toggleFavorite(Map<String, dynamic> meal) async {
    final id = _mealId(meal);
    final already = favoriteMealIds.contains(id);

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
        allMeals = meals;
        filteredMeals = meals;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => isLoading = false);
      _showSnack('Failed to load category meals.');
    }
  }

  Widget _buildHeaderCard() {
    return Padding(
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
    );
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
        filteredMeals = List.from(allMeals);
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

  /// MEAL TAP → LOAD DETAILS
  Future<void> _onMealTap(Map<String, dynamic> meal) async {
    final mealId = (meal['idMeal'] ?? '').toString();
    if (mealId.isEmpty) return;

    try {
      final detailedMeal = await apiService.getMealById(mealId);

      if (!mounted) return;

      _showMealDetailSheet(detailedMeal);
    } catch (_) {
      if (!mounted) return;

      _showSnack('Failed to load meal details.');
    }
  }

  /// MEAL DETAIL MODAL
  void _showMealDetailSheet(Map<String, dynamic> meal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.network(
                (meal['strMealThumb'] ?? '').toString(),
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
              const SizedBox(height: 12),
              Text(
                (meal['strMeal'] ?? 'Meal').toString(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                (meal['strInstructions'] ?? 'No instructions available.')
                    .toString(),
              ),
            ],
          ),
        );
      },
    );
  }

  /// GRID CARD WITH FAVORITE ICON
  Widget _buildMealGridCard(Map<String, dynamic> meal) {
    final mealId = (meal['idMeal'] ?? '').toString();
    final isFavorite = favoriteMealIds.contains(mealId);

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
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    child: Image.network(
                      (meal['strMealThumb'] ?? '').toString(),
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),

                  /// ❤️ FAVORITE BUTTON
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => _toggleFavorite(meal),
                      child: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite ? Colors.red : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                (meal['strMeal'] ?? 'Meal').toString(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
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
    );
  }

  Widget _buildMealsContent(int crossAxisCount) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredMeals.isEmpty) {
      return const Center(child: Text('No meals found.'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredMeals.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final meal = filteredMeals[index];
        final mealId = (meal['idMeal'] ?? '').toString();
        final isFav = favoriteMealIds.contains(mealId);

        return _MealGridCard(
          meal: meal,
          isFavorite: isFav,
          onFavorite: () => _toggleFavorite(meal),
          onTap: () => _onMealTap(meal),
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
            _CategoryHeader(
              categoryName: widget.categoryName,
              categoryThumb: widget.categoryThumb,
            ),
            _CategorySearchField(
              controller: searchController,
              hint: 'Search in ${widget.categoryName}',
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadMeals,
                child: _buildMealsContent(crossAxisCount),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Small private widgets for CategoryMealsScreen ---

class _CategoryHeader extends StatelessWidget {
  final String categoryName;
  final String? categoryThumb;
  const _CategoryHeader({
    required this.categoryName,
    this.categoryThumb,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                    (categoryThumb ?? '').isEmpty
                        ? const Icon(Icons.fastfood)
                        : Image.network(
                          categoryThumb!,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (context, error, stackTrace) =>
                                  const Icon(Icons.fastfood),
                        ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoryName,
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
    );
  }
}

class _CategorySearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const _CategorySearchField({
    required this.controller,
    required this.hint,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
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
    );
  }
}

class _MealGridCard extends StatelessWidget {
  final Map<String, dynamic> meal;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const _MealGridCard({
    required this.meal,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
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
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    child: Image.network(
                      (meal['strMealThumb'] ?? '').toString(),
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (context, error, stackTrace) =>
                              Container(color: Colors.grey.shade200),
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
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                (meal['strMeal'] ?? 'Meal').toString(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
