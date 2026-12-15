import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// The picture for a food CATEGORY (the server's shopping section, mapped in
/// `FoodDto`), never for the specific food: one icon per category so foods
/// of different kinds don't all look the same.
IconData foodCategoryIcon(String category) {
  switch (category) {
    case 'redFruit':
      return Icons.circle;
    case 'greenFruit':
      return Icons.eco_rounded;
    case 'naturalSugar':
      return Icons.cookie_rounded;
    case 'dairy':
      return Icons.egg_alt_rounded;
    case 'cookedProtein':
      return Icons.kebab_dining_rounded;
    case 'carb':
      return Icons.rice_bowl_rounded;
    case 'nuts':
      return Icons.grain_rounded;
    default:
      return Icons.restaurant_rounded;
  }
}

/// FoodTagIcon (component 8, section 2.3) — the food tile: a rounded square
/// tinted by nutritional CATEGORY, with that category's icon. The same tile
/// in food search and meal details. Deliberately its own widget so it is
/// never confused with MealTypeIcon (2.2) (section 8, point 6).
class FoodTagIcon extends StatelessWidget {
  final String category;
  final double size;
  const FoodTagIcon({super.key, required this.category, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.foodTagBg(category),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(foodCategoryIcon(category),
          color: AppColors.foodTagIcon(category), size: size * 0.5),
    );
  }
}
