import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/core/theme/app_theme.dart';
import 'package:healthylife_ai/domain/entities/meal_entities.dart';
import 'package:healthylife_ai/l10n/l10n.dart';
import 'package:healthylife_ai/presentation/bloc/meal_log/meal_log_cubit.dart';
import 'package:healthylife_ai/presentation/bloc/meal_plan/meal_plan_cubit.dart';
import 'package:healthylife_ai/presentation/screens/home_dashboard_screen.dart';
import 'package:healthylife_ai/presentation/screens/quantity_selector_screen.dart';
import 'package:healthylife_ai/presentation/widgets/gradient_cta_button.dart';
import 'package:healthylife_ai/presentation/widgets/home_day.dart';
import 'package:healthylife_ai/presentation/widgets/meal_logged_snack.dart';

import '../../helpers/app_font.dart';
import '../../helpers/app_providers.dart';
import '../../helpers/sample_meal_plan.dart';
import '../../helpers/scripted_api.dart';

/// One confirmation for every log: a compact card over the screen the patient
/// came from, with what was logged, the day's calories against the target,
/// «تراجع» and «تم».
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() async {
    expect(await loadAppFont(), isTrue);
  });

  Map<String, Object?> savedLog() => {
        'id': 90,
        'food': {
          'id': 3,
          'name_ar': 'بيض مسلوق',
          'name_en': 'Boiled egg',
          'status': 'approved',
          'calories_per_100g': 155,
          'protein_g_per_100g': 13,
          'carbs_g_per_100g': 1,
          'fat_g_per_100g': 11,
        },
        'quantity_grams': 100,
        'macros': {'calories': 155, 'protein_g': 13, 'carbs_g': 1, 'fat_g': 11},
        'meal_item_id': 55,
        'meal_type': 'breakfast',
        'is_on_plan': true,
        'log_kind': 'planned',
        'logged_at': DateTime.now().toUtc().toIso8601String(),
        'editable_until': DateTime.now()
            .add(const Duration(hours: 24))
            .toUtc()
            .toIso8601String(),
      };

  Future<(AppDependencies, ScriptedApi)> pump(
      WidgetTester tester, Widget screen) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2400);
    addTearDown(tester.view.reset);
    final api = ScriptedApi({
      'POST me/meal-logs': (SentRequest _) => savedLog(),
      'GET me/meal-logs': {
        'data': <Object>[],
        'meta': {'current_page': 1, 'last_page': 1}
      },
      'DELETE me/meal-logs/90': null,
    });
    final deps = AppDependencies.inMemory(
        mealPlanSource: FakeMealPlanSource(samplePlanJson()), api: api);
    await tester.pumpWidget(
        appProviders(screen, dependencies: deps, theme: AppTheme.light));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    return (deps, api);
  }

  Future<void> waitForCard(WidgetTester tester) async {
    for (var i = 0;
        i < 40 && find.byType(MealLoggedCard).evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> logNextMeal(WidgetTester tester) async {
    await tester.tap(find.descendant(
        of: find.byWidgetPredicate((w) => w is HomeMealTile && w.isNext),
        matching: find.text(ar.mealAte)));
    await tester.pump();
    await waitForCard(tester);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  }

  testWidgets('the card shows the day\'s calories against the target',
      (tester) async {
    await pump(tester, const HomeDashboardScreen());
    await logNextMeal(tester);

    final context = tester.element(find.byType(HomeDashboardScreen));
    final eaten = context.read<MealLogCubit>().state.totalCalories;
    final target = context
        .read<MealPlanCubit>()
        .state
        .dataOrNull!
        .totalOn(DateTime.now())
        .calories
        .round();
    final card = find.byType(MealLoggedCard);
    expect(card, findsOneWidget);
    expect(
        find.descendant(
            of: card,
            matching: find.text(ar.homeKcalOfTarget('$eaten', '$target'))),
        findsOneWidget);
    expect(
        find.descendant(
            of: card, matching: find.byType(LinearProgressIndicator)),
        findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(ar.mealUndo)),
        findsOneWidget);
    await unmount(tester);
  });

  testWidgets('«تم» closes the card and keeps the log', (tester) async {
    final (_, api) = await pump(tester, const HomeDashboardScreen());
    await logNextMeal(tester);

    await tester.tap(find.text(ar.mealLoggedDone));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(MealLoggedCard), findsNothing);
    expect(api.to('DELETE', 'me/meal-logs/90'), isEmpty);
    await unmount(tester);
  });

  testWidgets(
      'an off-plan log returns to where the patient was, with the same card',
      (tester) async {
    const food = SearchableFood(
        name: 'زبادي مضاف', caloriesPer100g: 59, macro: 'protein');
    await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const QuantitySelectorScreen(food: food))),
                child: const Text('host'),
              ),
            ),
          ),
        ));
    await tester.tap(find.text('host'));
    // The amount screen animates without end, so pump a fixed time.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final confirm = find.text(ar.quantityConfirm);
    await tester.scrollUntilVisible(confirm, 240,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(
        find.ancestor(of: confirm, matching: find.byType(GradientCtaButton)));
    await tester.pump();
    await waitForCard(tester);

    expect(find.byType(QuantitySelectorScreen), findsNothing);
    expect(find.text('host'), findsOneWidget);
    expect(find.text(ar.mealLoggedSnack(food.name)), findsOneWidget);
    expect(find.text(ar.mealUndo), findsOneWidget);
    await unmount(tester);
  });
}
