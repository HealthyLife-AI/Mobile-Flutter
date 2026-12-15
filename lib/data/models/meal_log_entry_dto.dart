import '../../domain/entities/meal_entities.dart';
import 'meal_dto.dart';
import 'package:clock/clock.dart';

/// Wire-format persistence for a logged meal entry (local storage). Planned
/// meals are embedded so the daily log can render them after a restart
/// without refetching the plan. The logs sent to the server are kept too, so
/// the entry can be deleted there (API guide 6.4).
class MealLogEntryDto {
  const MealLogEntryDto({
    required this.id,
    required this.name,
    required this.calories,
    required this.grams,
    required this.loggedAt,
    required this.isOffPlan,
    this.plannedMeal,
    this.sentLogs = const [],
    this.food,
  });

  final String id;
  final String name;
  final int calories;
  final int grams;
  final DateTime loggedAt;
  final bool isOffPlan;
  final MealDto? plannedMeal;
  final List<SentMealLog> sentLogs;
  final SearchableFood? food;

  factory MealLogEntryDto.fromJson(Map<String, dynamic> json) =>
      MealLogEntryDto(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        calories: (json['calories'] as num?)?.toInt() ?? 0,
        grams: (json['grams'] as num?)?.toInt() ?? 0,
        loggedAt:
            DateTime.tryParse(json['loggedAt'] as String? ?? '') ?? clock.now(),
        isOffPlan: json['isOffPlan'] as bool? ?? false,
        plannedMeal: json['plannedMeal'] is Map<String, dynamic>
            ? MealDto.fromJson(json['plannedMeal'] as Map<String, dynamic>)
            : null,
        sentLogs: [
          if (json['sentLogs'] case final List<dynamic> logs)
            for (final log in logs)
              if (log case {'key': final String key})
                SentMealLog(
                  key: key,
                  serverId: (log['id'] as num?)?.toInt(),
                  editableUntil:
                      DateTime.tryParse(log['editableUntil'] as String? ?? ''),
                ),
        ],
        food: json['food'] is Map<String, dynamic>
            ? _foodFromJson(json['food'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'calories': calories,
        'grams': grams,
        'loggedAt': loggedAt.toIso8601String(),
        'isOffPlan': isOffPlan,
        if (plannedMeal != null) 'plannedMeal': plannedMeal!.toJson(),
        if (sentLogs.isNotEmpty)
          'sentLogs': [
            for (final log in sentLogs)
              {
                'key': log.key,
                if (log.serverId != null) 'id': log.serverId,
                if (log.editableUntil != null)
                  'editableUntil': log.editableUntil!.toIso8601String(),
              },
          ],
        if (food != null) 'food': _foodToJson(food!),
      };

  MealLogEntry toEntity() => MealLogEntry(
        id: id,
        name: name,
        calories: calories,
        grams: grams,
        loggedAt: loggedAt,
        isOffPlan: isOffPlan,
        plannedMeal: plannedMeal?.toEntity(),
        sentLogs: sentLogs,
        food: food,
      );

  factory MealLogEntryDto.fromEntity(MealLogEntry e) => MealLogEntryDto(
        id: e.id,
        name: e.name,
        calories: e.calories,
        grams: e.grams,
        loggedAt: e.loggedAt,
        isOffPlan: e.isOffPlan,
        plannedMeal:
            e.plannedMeal == null ? null : MealDto.fromEntity(e.plannedMeal!),
        sentLogs: e.sentLogs,
        food: e.food,
      );
}

/// The food as the device keeps it, so the amount screen can open it again.
Map<String, dynamic> _foodToJson(SearchableFood f) => {
      if (f.id != null) 'id': f.id,
      'name': f.name,
      'caloriesPer100g': f.caloriesPer100g,
      'macro': f.macro,
      'category': f.category,
      'allergens': f.allergens,
      if (f.proteinPer100g != null) 'proteinPer100g': f.proteinPer100g,
      if (f.carbsPer100g != null) 'carbsPer100g': f.carbsPer100g,
      if (f.fatPer100g != null) 'fatPer100g': f.fatPer100g,
    };

SearchableFood? _foodFromJson(Map<String, dynamic> json) {
  final name = json['name'];
  if (name is! String || name.isEmpty) return null;
  return SearchableFood(
    id: (json['id'] as num?)?.toInt(),
    name: name,
    caloriesPer100g: (json['caloriesPer100g'] as num?)?.toInt() ?? 0,
    macro: json['macro'] as String? ?? 'default',
    category: json['category'] as String? ?? 'default',
    allergens: [
      if (json['allergens'] case final List<dynamic> groups)
        ...groups.whereType<String>(),
    ],
    proteinPer100g: (json['proteinPer100g'] as num?)?.toDouble(),
    carbsPer100g: (json['carbsPer100g'] as num?)?.toDouble(),
    fatPer100g: (json['fatPer100g'] as num?)?.toDouble(),
  );
}
