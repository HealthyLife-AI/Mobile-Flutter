/// The patient's active meal plan from `GET /me/meal-plan` (API guide 5.1).
///
/// Pure Dart: no Flutter imports, no wire format.
library;

import 'meal_entities.dart';

/// `meals[].name` on the wire. [other] keeps a meal the app does not know
/// yet instead of dropping it.
enum PlanMealType { breakfast, snack, lunch, dinner, other }

/// `{calories, protein_g, carbs_g, fat_g}` (5.1).
class Macros {
  const Macros({
    this.calories = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });

  static const Macros zero = Macros();

  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  Macros operator +(Macros other) => Macros(
        calories: calories + other.calories,
        proteinG: proteinG + other.proteinG,
        carbsG: carbsG + other.carbsG,
        fatG: fatG + other.fatG,
      );
}

/// `cost_tier` on a plan item (API guide 5.1). Only [economical] gets a badge.
/// Null on the wire (not tagged yet) reads as [unknown].
enum FoodCostTier { economical, standard, premium, unknown }

/// `prep_level` on a plan item. [noCook] and [easy] get a badge.
enum FoodPrepLevel { noCook, easy, normal, unknown }

/// One planned food, or one of its alternatives. Its [id] is the
/// `meal_item_id` a log of it carries (6.1). The nutritionist swapping a food
/// gives the item a new id, so ids are never kept across plan reads.
/// A recipe on a plan item (API: `items[].recipe`): the steps and ingredients,
/// shown on the meal screen. It travels with the plan, so it is cached offline
/// with it. Null on an item that is an ordinary food.
class PlanRecipe {
  const PlanRecipe({
    required this.name,
    required this.servings,
    required this.gramsLoggable,
    this.hasPhoto = false,
    this.instructions = const [],
    this.ingredients = const [],
  });

  final String name;
  final int servings;

  /// False when the recipe has no cooked weight: it is logged in servings
  /// only and never offered the grams screen.
  final bool gramsLoggable;

  /// The recipe has a photo; fetched by the food's id, never by the URL the
  /// server sends (the app only talks to its own API base).
  final bool hasPhoto;
  final List<String> instructions;
  final List<PlanRecipeIngredient> ingredients;
}

class PlanRecipeIngredient {
  const PlanRecipeIngredient(
      {this.nameAr, this.nameEn, required this.grams, this.note});

  final String? nameAr;
  final String? nameEn;
  final double grams;
  final String? note;

  /// The name in the app's language, falling back to the other one.
  String nameFor({required bool arabic}) =>
      (arabic ? nameAr ?? nameEn : nameEn ?? nameAr) ?? '';
}

class PlanItem {
  const PlanItem({
    required this.id,
    required this.food,
    required this.quantityGrams,
    required this.macros,
    this.alternatives = const [],
    this.costTier = FoodCostTier.unknown,
    this.prepLevel = FoodPrepLevel.unknown,
    this.recipe,
  });

  final int id;

  /// The food object (5.2). Always has a server id, since a log needs one.
  final SearchableFood food;
  final int quantityGrams;

  /// For an alternative: the values "if you eat this instead" (5.1).
  final Macros macros;
  final List<PlanItem> alternatives;
  final FoodCostTier costTier;
  final FoodPrepLevel prepLevel;

  /// Set when the food is a recipe.
  final PlanRecipe? recipe;

  /// Shows the "economical" badge (meal detail and alternatives only).
  bool get isEconomical => costTier == FoodCostTier.economical;

  /// The alternatives with economical and no-cook ones first, the rest in
  /// the nutritionist's order.
  List<PlanItem> get alternativesByEase {
    int rank(PlanItem item) =>
        (item.isEconomical ? 0 : 2) +
        (item.prepLevel == FoodPrepLevel.noCook ? 0 : 1);
    final indexed = alternatives.indexed.toList()
      ..sort((a, b) {
        final byRank = rank(a.$2).compareTo(rank(b.$2));
        return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
      });
    return [for (final (_, item) in indexed) item];
  }
}

/// One physical activity the nutritionist set (`activities[]`, 5.1).
class PlanActivity {
  const PlanActivity({
    required this.id,
    required this.title,
    required this.durationMinutes,
    required this.timesPerDay,
    this.description,
    this.daysPerWeek,
    this.sortOrder = 0,
  });

  final int id;
  final String title;
  final String? description;
  final int durationMinutes;
  final int timesPerDay;

  /// Null: no days badge.
  final int? daysPerWeek;
  final int sortOrder;
}

class PlanMeal {
  const PlanMeal({
    required this.id,
    required this.type,
    required this.macros,
    required this.items,
    this.dayIndex,
  });

  final int id;
  final PlanMealType type;

  /// Null: the meal repeats every day. 0–6: Monday–Sunday (5.1).
  final int? dayIndex;

  /// Planned items only; alternatives are not counted (5.1).
  final Macros macros;
  final List<PlanItem> items;

  bool isOn(DateTime day) => dayIndex == null || dayIndex == dayIndexOf(day);

  /// The plan's day index for [day]. Dart counts Monday as 1, the plan as 0.
  static int dayIndexOf(DateTime day) => day.weekday - 1;
}

class MealPlan {
  const MealPlan({
    required this.id,
    required this.meals,
    this.startDate,
    this.summaryByDay = const {},
    this.patientInstructions = const [],
    this.activities = const [],
  });

  final int id;

  /// The plan's first day, when the server sends one.
  final DateTime? startDate;

  /// In the order the nutritionist arranged them.
  final List<PlanMeal> meals;

  /// Planned totals per day index (0–6), as the server summed them.
  final Map<int, Macros> summaryByDay;

  /// The nutritionist's instructions to the patient, one entry per line
  /// (`patient_instructions`). Empty when they wrote nothing: the card is
  /// hidden, never shown blank. Health data: never logged.
  final List<String> patientInstructions;

  /// In `sort_order`. Empty: the physical-activity section is hidden.
  final List<PlanActivity> activities;

  /// A day's menu: the daily meals plus that weekday's meals (5.1).
  List<PlanMeal> mealsOn(DateTime day) => [
        for (final meal in meals)
          if (meal.isOn(day)) meal
      ];

  /// The day's planned totals. Uses the server's summary, and adds up the
  /// day's meals when the summary has no entry for that day.
  Macros totalOn(DateTime day) =>
      summaryByDay[PlanMeal.dayIndexOf(day)] ??
      mealsOn(day).fold(Macros.zero, (total, meal) => total + meal.macros);
}
