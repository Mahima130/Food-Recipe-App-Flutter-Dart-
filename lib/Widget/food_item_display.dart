import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:food_recipe/Provider/favourite_provider.dart';
import 'package:food_recipe/views/recipe_detail_screen.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';

class FoodItemDisplay extends StatelessWidget {
  final DocumentSnapshot<Object?> documentSnapshot;

  const FoodItemDisplay({super.key, required this.documentSnapshot});

  @override
  Widget build(BuildContext context) {
    // Safe data extraction with proper error handling
    final data = documentSnapshot.data() as Map<String, dynamic>?;

    if (data == null) {
      return _buildErrorWidget();
    }

    try {
      final String name = data['name']?.toString() ?? 'Unknown Recipe';
      final String image = data['image']?.toString() ?? '';
      final String calories = _parseToString(data['cal'], '0');
      final String cookingTime = data['Cooking Time']?.toString() ?? '0 min';

      // Extract rating data - using your Firestore field names
      final double rating = _parseToDouble(data['rating'], 0.0);
      final int reviewCount = _parseToInt(data['reviews'], 0);

      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  RecipeDetailScreen(documentSnapshot: documentSnapshot),
            ),
          );
        },
        child: Container(
          width: 200,
          margin: const EdgeInsets.only(right: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildImageSection(context, image, name),
              const SizedBox(height: 10),
              _buildRecipeName(name),
              const SizedBox(height: 8),
              _buildRecipeInfo(calories, cookingTime),
              const SizedBox(height: 6),
              _buildRatingSection(rating, reviewCount),
            ],
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error in FoodItemDisplay: $e');
      return _buildErrorWidget();
    }
  }

  Widget _buildErrorWidget() {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 15),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: 140,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: Colors.grey.shade200,
            ),
            child: const Icon(Iconsax.warning_2, size: 40, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          const Text(
            "Error loading recipe",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection(
    BuildContext context,
    String imageUrl,
    String recipeName,
  ) {
    return Stack(
      children: [
        // Hero widget wrapping just the image container
        Hero(
          tag: documentSnapshot['image'], // Use unique tag with document ID
          child: Container(
            width: double.infinity,
            height: 140,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: Colors.grey.shade200,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      semanticLabel: 'Image of $recipeName',
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey.shade300,
                          child: const Icon(
                            Iconsax.gallery,
                            size: 40,
                            color: Colors.grey,
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                : null,
                            strokeWidth: 2,
                            color: Theme.of(context).primaryColor,
                          ),
                        );
                      },
                    )
                  : Container(
                      color: Colors.grey.shade300,
                      child: const Icon(
                        Iconsax.gallery,
                        size: 40,
                        color: Colors.grey,
                      ),
                    ),
            ),
          ),
        ),
        // Favorite button positioned outside Hero to avoid animation conflicts
        Positioned(
          top: 8,
          right: 8,
          child: Consumer<FavoriteProvider>(
            builder: (context, provider, child) {
              final isFavorited = provider.isExist(documentSnapshot);

              return Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isFavorited ? Iconsax.heart5 : Iconsax.heart,
                      key: ValueKey(isFavorited),
                      size: 20,
                    ),
                  ),
                  color: isFavorited ? Colors.red : Colors.black54,
                  padding: EdgeInsets.zero,
                  tooltip: isFavorited
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                  onPressed: () => _handleFavoriteToggle(
                    context,
                    provider,
                    isFavorited,
                    recipeName,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _handleFavoriteToggle(
    BuildContext context,
    FavoriteProvider provider,
    bool isFavorited,
    String recipeName,
  ) {
    provider.toggleFavorite(documentSnapshot);

    // Show feedback with recipe name
    final snackBar = SnackBar(
      content: Text(
        isFavorited
            ? 'Removed "$recipeName" from favorites'
            : 'Added "$recipeName" to favorites',
      ),
      duration: const Duration(seconds: 1),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
  }

  Widget _buildRecipeName(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          height: 1.2,
        ),
      ),
    );
  }

  Widget _buildRecipeInfo(String calories, String cookingTime) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          // Calories section
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Iconsax.flash_1, size: 14, color: Colors.orange.shade600),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    "$calories Cal",
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Cooking time section
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Iconsax.clock, size: 14, color: Colors.blue.shade600),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    cookingTime,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // NEW: Rating section widget
  Widget _buildRatingSection(double rating, int reviewCount) {
    // Only show rating if there are reviews or rating > 0
    if (rating <= 0 && reviewCount <= 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(Iconsax.star1, size: 14, color: Colors.amber.shade600),
          const SizedBox(width: 4),
          Text(
            rating > 0 ? rating.toStringAsFixed(1) : '0.0',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              reviewCount > 0 ? '$reviewCount reviews' : 'No Reviews',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for safe type conversion
  String _parseToString(dynamic value, String fallback) {
    if (value == null) return fallback;
    return value.toString();
  }

  // NEW: Helper method for safe double conversion
  double _parseToDouble(dynamic value, double fallback) {
    if (value == null) return fallback;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      return parsed ?? fallback;
    }
    return fallback;
  }

  // NEW: Helper method for safe int conversion
  int _parseToInt(dynamic value, int fallback) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) {
      final parsed = int.tryParse(value);
      return parsed ?? fallback;
    }
    return fallback;
  }
}
