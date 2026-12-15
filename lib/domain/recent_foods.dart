import 'entities/meal_entities.dart';

/// The foods the patient logged from search, newest first, each once, at
/// most [limit]: the search offers them before anything is typed. Read from
/// the log kept on the device, so it needs no request. A food the server does
/// not know (a manual estimate) cannot be logged again, so it is left out.
List<SearchableFood> recentFoods(List<MealLogEntry> entries, {int limit = 5}) {
  final newestFirst = [
    for (final entry in entries)
      if (entry.isOffPlan && entry.food?.id != null) entry,
  ]..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
  final seen = <int>{};
  return [
    for (final entry in newestFirst)
      if (seen.add(entry.food!.id!)) entry.food!,
  ].take(limit).toList();
}
