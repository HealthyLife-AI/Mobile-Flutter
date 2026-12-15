import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/domain/entities/meal_entities.dart';
import 'package:healthylife_ai/domain/recent_foods.dart';

SearchableFood _food(int? id, String name) =>
    SearchableFood(name: name, caloriesPer100g: 100, macro: 'carb', id: id);

MealLogEntry _entry(int minute, {SearchableFood? food, bool offPlan = true}) =>
    MealLogEntry(
      id: 'e$minute',
      name: food?.name ?? 'Lunch',
      calories: 100,
      grams: 100,
      loggedAt: DateTime(2026, 12, 15, 10, minute),
      isOffPlan: offPlan,
      food: food,
    );

void main() {
  test('the foods eaten off-plan, newest first, each once', () {
    final rice = _food(3, 'Rice');
    final eggs = _food(9, 'Eggs');
    final foods = recentFoods([
      _entry(1, food: rice),
      _entry(5, food: eggs),
      _entry(9, food: rice),
    ]);

    expect(foods.map((f) => f.name), ['Rice', 'Eggs']);
  });

  test('plan meals, old entries without a food, and made-up foods are left out',
      () {
    final foods = recentFoods([
      _entry(1, offPlan: false),
      _entry(2),
      _entry(3, food: _food(null, 'Estimate')),
      _entry(4, food: _food(3, 'Rice')),
    ]);

    expect(foods.map((f) => f.name), ['Rice']);
  });

  test('at most five', () {
    final foods = recentFoods([
      for (var i = 0; i < 8; i++) _entry(i, food: _food(i + 1, 'Food $i')),
    ]);

    expect(foods.map((f) => f.name),
        ['Food 7', 'Food 6', 'Food 5', 'Food 4', 'Food 3']);
  });
}
