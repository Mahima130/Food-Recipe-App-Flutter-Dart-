import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:food_recipe/Widget/banner.dart';
import 'package:food_recipe/Widget/food_item_display.dart';
import 'package:food_recipe/Widget/my_icon_button.dart';
import 'package:food_recipe/utils/constants.dart';
import 'package:food_recipe/views/view_all_items.dart';
import 'package:iconsax/iconsax.dart';

class MtAppHomeScreen extends StatefulWidget {
  const MtAppHomeScreen({super.key});

  @override
  State<MtAppHomeScreen> createState() => _MtAppHomeScreenState();
}

class _MtAppHomeScreenState extends State<MtAppHomeScreen> {
  String category = "All";
  String searchQuery = "";
  final TextEditingController searchController = TextEditingController();
  List<DocumentSnapshot> allRecipesList = [];
  List<DocumentSnapshot> filteredRecipesList = [];

  final CollectionReference categoriesItems = FirebaseFirestore.instance
      .collection("App-Category");

  // Query getters for filtering recipes
  Query get filteredRecipes => FirebaseFirestore.instance
      .collection("Recipe-Collection")
      .where('category', isEqualTo: category);

  Query get allRecipes =>
      FirebaseFirestore.instance.collection("Recipe-Collection");

  Query get selectedRecipes => category == "All" ? allRecipes : filteredRecipes;

  @override
  void initState() {
    super.initState();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      searchQuery = searchController.text.toLowerCase().trim();
    });
  }

  List<DocumentSnapshot> _filterRecipes(List<DocumentSnapshot> recipes) {
    if (searchQuery.isEmpty) {
      return recipes;
    }

    return recipes.where((recipe) {
      final data = recipe.data() as Map<String, dynamic>?;
      if (data == null) return false;

      final name = data['name']?.toString().toLowerCase() ?? '';
      final ingredients = data['ingredients'] as List? ?? [];
      final category = data['category']?.toString().toLowerCase() ?? '';

      // Search in recipe name
      if (name.contains(searchQuery)) {
        return true;
      }

      // Search in category
      if (category.contains(searchQuery)) {
        return true;
      }

      // Search in ingredients
      for (var ingredient in ingredients) {
        if (ingredient.toString().toLowerCase().contains(searchQuery)) {
          return true;
        }
      }

      return false;
    }).toList();
  }

  void _clearSearch() {
    searchController.clear();
    setState(() {
      searchQuery = "";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    _buildSearchBar(),
                    const BannerToExplore(),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        "Categories",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _buildCategorySelector(),
                    const SizedBox(height: 10),
                    _buildQuickEasyHeader(),
                  ],
                ),
              ),
              _buildFoodItemsList(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            "What are you\ncooking today?",
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
        ),
        MyIconButton(icon: Iconsax.notification, pressed: () {}),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: TextField(
        controller: searchController,
        decoration: InputDecoration(
          filled: true,
          prefixIcon: const Icon(Iconsax.search_normal, color: Colors.grey),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: _clearSearch,
                )
              : null,
          fillColor: Colors.white,
          border: InputBorder.none,
          hintText: "Search any recipes",
          hintStyle: const TextStyle(color: Colors.grey),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: kPrimaryColor, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    return StreamBuilder<QuerySnapshot>(
      stream: categoriesItems.snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: SizedBox(height: 50, child: CircularProgressIndicator()),
          );
        }

        return SizedBox(
          height: 50, // Fixed height to prevent alignment issues
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.center, // Center align items
              children: List.generate(snapshot.data!.docs.length, (index) {
                final categoryName =
                    snapshot.data!.docs[index]["name"] as String;
                final isSelected = category == categoryName;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      category = categoryName;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      color: isSelected ? kPrimaryColor : Colors.white,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: kPrimaryColor.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : [],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12, // Consistent padding
                    ),
                    margin: const EdgeInsets.only(right: 12),
                    alignment: Alignment.center, // Center the text
                    child: Text(
                      categoryName,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                        fontSize: 14, // Consistent font size
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickEasyHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          searchQuery.isNotEmpty ? "Search Results" : "Quick & Easy",
          style: const TextStyle(
            fontSize: 20,
            letterSpacing: 0.1,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (searchQuery.isEmpty)
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ViewAllItems()),
              );
            },
            child: const Text(
              "View all",
              style: TextStyle(
                color: kBannerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFoodItemsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: selectedRecipes.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print('Firestore Error: ${snapshot.error}');
          return Container(
            height: 250,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.warning_2, size: 48, color: Colors.red.shade400),
                const SizedBox(height: 16),
                Text(
                  "Error loading recipes",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  "Please check your data format",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return const SizedBox(
            height: 250,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final allRecipes = snapshot.data?.docs ?? [];
        final filteredRecipes = _filterRecipes(allRecipes);

        if (filteredRecipes.isEmpty) {
          return Container(
            height: 250,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  searchQuery.isNotEmpty
                      ? Iconsax.search_normal
                      : Iconsax.document,
                  size: 48,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  searchQuery.isNotEmpty
                      ? "No recipes found for '$searchQuery'"
                      : "No recipes found",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                if (searchQuery.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Try searching for something else",
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                ],
              ],
            ),
          );
        }

        return SizedBox(
          height: 250,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 15, right: 15, top: 5),
            itemCount: filteredRecipes.length,
            itemBuilder: (context, index) {
              return FoodItemDisplay(documentSnapshot: filteredRecipes[index]);
            },
          ),
        );
      },
    );
  }
}
