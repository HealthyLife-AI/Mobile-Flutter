import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/core/theme/app_theme.dart';
import 'package:healthylife_ai/presentation/screens/meal_detail_screen.dart';
import 'package:healthylife_ai/presentation/widgets/food_tag_icon.dart';

import '../../helpers/app_font.dart';
import '../../helpers/app_providers.dart';
import '../../helpers/sample_meal_plan.dart';

/// Food tiles: one picture per food category (from the server's shopping
/// section), the same tile in search and in meal details — not one
/// generic icon for every food.
void main() {
  setUpAll(() async => expect(await loadAppFont(), isTrue));

  Future<void> pumpTile(WidgetTester tester, String category) =>
      tester.pumpWidget(MaterialApp(
          home: Center(child: FoodTagIcon(category: category, size: 48))));

  test('each category has its own icon', () {
    const categories = [
      'greenFruit',
      'cookedProtein',
      'dairy',
      'carb',
      'nuts',
      'default'
    ];
    final icons = {for (final c in categories) foodCategoryIcon(c)};
    expect(icons, hasLength(categories.length));
    expect(foodCategoryIcon('cookedProtein'), Icons.kebab_dining_rounded);
    expect(foodCategoryIcon('carb'), Icons.rice_bowl_rounded);
    expect(foodCategoryIcon('dairy'), Icons.egg_alt_rounded);
    expect(foodCategoryIcon('greenFruit'), Icons.eco_rounded);
    expect(foodCategoryIcon('unknown'), Icons.restaurant_rounded);
  });

  testWidgets('the tile is a rounded square, not a circle', (tester) async {
    await pumpTile(tester, 'carb');
    final box = tester.widget<Container>(find.descendant(
        of: find.byType(FoodTagIcon), matching: find.byType(Container)));
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.rectangle);
    expect(decoration.borderRadius, isNotNull);
  });

  testWidgets('meal details shows each food with its category tile',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2000);
    addTearDown(tester.view.reset);
    final deps = AppDependencies.inMemory(
        mealPlanSource: FakeMealPlanSource(samplePlanJson()));
    await tester.pumpWidget(appProviders(MealDetailScreen(meal: sampleLunch()),
        dependencies: deps, theme: AppTheme.light));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 600));
    }

    // Chicken and fish are meat_poultry_fish; rice is grains_starches.
    expect(find.byIcon(Icons.kebab_dining_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.rice_bowl_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
