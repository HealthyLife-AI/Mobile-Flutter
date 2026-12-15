import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/domain/entities/meal_entities.dart';
import 'package:healthylife_ai/presentation/screens/food_search_screen.dart';
import 'package:healthylife_ai/presentation/screens/quantity_selector_screen.dart';

import '../../helpers/app_font.dart';
import '../../helpers/screen_fixtures.dart';

/// Off-plan food: search → amount → log. Nothing is logged from the list;
/// the amount screen has one control, quick amounts, and a log button that
/// is always on screen with the calories it adds.
const _typeToSearch = 'اكتب حرفين على الأقل للبحث.';

void main() {
  setUpAll(() async {
    expect(await loadAppFont(), isTrue);
  });

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  Future<void> search(WidgetTester tester) async {
    await pumpScreen(
        tester, const Size(360, 800), (_) => const FoodSearchScreen(),
        act: (tester) async {
      await tester.enterText(find.byType(TextField).first, 'دجاج');
      await tester.pump(const Duration(milliseconds: 600));
    });
  }

  testWidgets('the search says what to do, without the reassurance banner',
      (tester) async {
    await search(tester);
    expect(find.text('اختر الطعام، ثم حدّد الكمية.'), findsOneWidget);
    expect(find.text('لا داعي للقلق، نحن معك'), findsNothing);
    expect(find.text('أكلت شيئاً آخر'), findsOneWidget);
    // The request card asks; it does not say who is waiting.
    expect(find.textContaining('بانتظارك'), findsNothing);
    await unmount(tester);
  });

  testWidgets('each result shows calories per 100 g and leads to the amount',
      (tester) async {
    await search(tester);
    final rows = find.text('الكمية');
    expect(rows, findsWidgets);
    expect(find.text('لكل 100 غ'), findsNWidgets(rows.evaluate().length));
    // No row reads as a portion that a tap would log.
    expect(find.text('100 غرام'), findsNothing);

    await tester.tap(rows.first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(QuantitySelectorScreen), findsOneWidget);
    await unmount(tester);
  });

  const food =
      SearchableFood(name: 'زبادي مضاف', caloriesPer100g: 59, macro: 'protein');

  testWidgets('the amount screen: one control, quick amounts, log on screen',
      (tester) async {
    await pumpScreen(tester, const Size(360, 800),
        (_) => const QuantitySelectorScreen(food: food));
    expect(find.text('كم أكلت؟'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);

    // 150 g of a 59 kcal/100 g food, on the button that stays on screen.
    final log = find.text('سجّل · 89 سعرة');
    expect(log, findsOneWidget);
    expect(tester.getBottomLeft(log).dy, lessThanOrEqualTo(800));

    await tester.tap(find.text('200 غ'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('سجّل · 118 سعرة'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('protein, carbs and fat follow the amount', (tester) async {
    const yoghurt = SearchableFood(
        name: 'زبادي مضاف',
        caloriesPer100g: 59,
        macro: 'protein',
        proteinPer100g: 10,
        carbsPer100g: 3.6,
        fatPer100g: 0.4);
    await pumpScreen(tester, const Size(360, 800),
        (_) => const QuantitySelectorScreen(food: yoghurt));
    // 150 g: 15 g protein, 5.4 g carbs, 0.6 g fat, each with its label.
    expect(find.text('البروتين 15 غ'), findsOneWidget);
    expect(find.text('الكربوهيدرات 5 غ'), findsOneWidget);
    expect(find.text('الدهون 1 غ'), findsOneWidget);

    await tester.tap(find.text('200 غ'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('البروتين 20 غ'), findsOneWidget);
    expect(find.text('الكربوهيدرات 7 غ'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a food without macros, like a manual estimate, shows none',
      (tester) async {
    await pumpScreen(tester, const Size(360, 800),
        (_) => const QuantitySelectorScreen(food: food));
    expect(find.textContaining('البروتين'), findsNothing);
    await unmount(tester);
  });
  testWidgets(
      'before typing, the foods eaten recently, each leading to the '
      'amount', (tester) async {
    late AppDependencies deps;
    await pumpScreen(
        tester,
        const Size(360, 800),
        (d) {
          deps = d;
          return Builder(
              builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const FoodSearchScreen())),
                  child: const Text('open')));
        },
        routes: (base) => {
              ...base,
              'POST me/meal-logs': {'id': 90}
            },
        act: (tester) async {
          // Logged the way the amount screen logs it, on the test's clock.
          unawaited(deps.mealLog.logFood(
              const SearchableFood(
                  name: 'شوفان', caloriesPer100g: 389, macro: 'carb', id: 4),
              grams: 40));
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 5)));
            await tester.pump(const Duration(milliseconds: 200));
          }
          await tester.tap(find.text('open'));
        });

    expect(find.text('أكلتها مؤخرًا'), findsOneWidget);
    expect(find.text('شوفان'), findsOneWidget);
    expect(find.text(_typeToSearch), findsNothing);

    await tester.tap(find.text('الكمية').first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(QuantitySelectorScreen), findsOneWidget);
    expect(find.text('شوفان'), findsWidgets);
    await unmount(tester);
  });

  testWidgets('with nothing eaten yet, it asks to type', (tester) async {
    await pumpScreen(
        tester, const Size(360, 800), (_) => const FoodSearchScreen());
    expect(find.text('أكلتها مؤخرًا'), findsNothing);
    expect(find.text(_typeToSearch), findsOneWidget);
    await unmount(tester);
  });
}
