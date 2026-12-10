import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/theme/app_theme.dart';
import 'package:healthylife_ai/domain/entities/meal_entities.dart';
import 'package:healthylife_ai/l10n/l10n.dart';
import 'package:healthylife_ai/presentation/widgets/today_plan.dart';

import '../../helpers/app_font.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/sample_meal_plan.dart';

/// Today plan shows the same meal actions as home: «سجّل» logs the meal as
/// planned, «بدّل» opens it to pick alternatives, only when it has any.
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() async => expect(await loadAppFont(), isTrue));

  Meal mealOf(int id) {
    final m = samplePlan().meals.firstWhere((m) => m.id == id);
    return Meal(
      id: '$id',
      name: 'وجبة $id',
      timeRange: '',
      calories: m.macros.calories.round(),
      items: [
        for (final i in m.items)
          MealItem(name: i.food.name, grams: i.quantityGrams)
      ],
      alternativesText: '',
      status: MealStatus.upcoming,
      iconEmojiSlot: 'sun_orange',
      source: m,
    );
  }

  Future<({int logs, int opens})> pumpCard(
      WidgetTester tester, Meal meal, Future<void> Function() act) async {
    var logs = 0, opens = 0;
    await tester.pumpWidget(localizedApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: PlanMealCard(
            meal: meal,
            highlighted: true,
            onOpen: () => opens++,
            onLog: () => logs++,
          ),
        ),
      ),
    ));
    await act();
    return (logs: logs, opens: opens);
  }

  testWidgets('«سجّل» logs and «بدّل» opens the meal', (tester) async {
    final lunch = mealOf(22); // chicken and rice have alternatives
    final logged = await pumpCard(tester, lunch, () async {
      await tester.tap(find.text(ar.mealAte));
    });
    expect(logged, (logs: 1, opens: 0));

    final swapped = await pumpCard(tester, lunch, () async {
      await tester.tap(find.text(ar.mealDetailsAndSwaps));
    });
    expect(swapped, (logs: 0, opens: 1));
    expect(find.text('بديل متاح'), findsNothing,
        reason: 'the «بدّل» button says it; no chip per food');
  });

  testWidgets('a meal without alternatives has no «بدّل»', (tester) async {
    await pumpCard(tester, mealOf(23), () async {}); // dinner: yogurt only
    expect(find.text(ar.mealAte), findsOneWidget);
    expect(find.text(ar.mealDetailsAndSwaps), findsNothing);
  });
}
