import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/l10n/l10n.dart';
import 'package:healthylife_ai/presentation/screens/meal_detail_screen.dart';

import '../../helpers/app_font.dart';
import '../../helpers/sample_meal_plan.dart';
import '../../helpers/screen_fixtures.dart';

/// The meal screen puts the choice first and keeps the log button and the
/// live totals on screen; every macro number carries its label, and each
/// alternative says how it differs from the planned food.
/// Design: docs/ux/core-flow-redesign.md §4 and §4.3.
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  const phone = Size(360, 800);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await loadAppFont(), isTrue);
    await loadMaterialIcons();
  });

  Future<void> open(WidgetTester tester) =>
      pumpScreen(tester, phone, (_) => MealDetailScreen(meal: sampleLunch()));

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  String grams(num g) => ar.commonGramsShortValue('$g');

  testWidgets(
      'the choice comes first and «سجّل» is on screen without scrolling',
      (tester) async {
    await open(tester);
    final log = find.byKey(MealDetailScreen.logButtonKey);
    expect(log, findsOneWidget);
    expect(find.text(ar.mealDetailLogMeal('الغداء')), findsOneWidget);
    expect(tester.getRect(log).bottom, lessThanOrEqualTo(phone.height));

    // The first choice is near the top, not under an explainer and a
    // calorie card.
    expect(
        tester.getRect(find.text('سمك فيليه')).top, lessThan(phone.height / 2));
    expect(find.text('مرونة الاستبدال الذكي'), findsNothing);
    await unmount(tester);
  });

  testWidgets('the totals update at once, each number with its label',
      (tester) async {
    await open(tester);
    // Lunch in the plan: 422 kcal, protein 50, carbs 36, fat 7.
    expect(find.text(ar.commonKcalValue('422')), findsOneWidget);
    expect(find.text('${ar.macroProtein} ${grams(50)}'), findsOneWidget);
    expect(find.text('${ar.macroCarbs} ${grams(36)}'), findsOneWidget);
    expect(find.text('${ar.macroHealthyFats} ${grams(7)}'), findsOneWidget);

    // Fish (192 kcal, 38 g protein, 3 g fat) in place of chicken (248, 45, 6).
    await tester.tap(find.text('سمك فيليه'));
    await tester.pump();
    expect(find.text(ar.commonKcalValue('366')), findsOneWidget);
    expect(find.text('${ar.macroProtein} ${grams(43)}'), findsOneWidget);
    expect(find.text('${ar.macroHealthyFats} ${grams(4)}'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('an alternative says how it differs from the planned food',
      (tester) async {
    await open(tester);
    // Fish vs chicken: 7 g less protein, 3 g less fat, same carbs.
    expect(
        find.text(ar.mealDetailLessOf(ar.macroProtein, '7')), findsOneWidget);
    expect(find.text(ar.mealDetailLessOf(ar.macroHealthyFats, '3')),
        findsOneWidget);
    // Sweet potato vs brown rice: 2 g more carbs.
    expect(find.text(ar.mealDetailMoreOf(ar.macroCarbs, '2')), findsOneWidget);
    // The planned foods themselves have no difference line.
    expect(
        find.textContaining('أكثر بـ').evaluate().length +
            find.textContaining('أقل بـ').evaluate().length,
        5,
        reason: 'fish: protein, fat; sweet potato: carbs, protein, fat');
    // The calorie difference keeps its sign in front of the number in RTL:
    // fish is 192 kcal against chicken's 248.
    expect(find.textContaining('\u2066(−56)\u2069', findRichText: true),
        findsOneWidget);
    await unmount(tester);
  });

  testWidgets('one line names the nutritionist whose plan this is',
      (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 50));
    expect(
        find.text(
            ar.mealDetailApprovedBy('female', 'د. فاطمة الزهراء عبد الرحمن')),
        findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the choices speak for themselves: no "choose one" chip',
      (tester) async {
    await open(tester);
    expect(find.text('اختر صنفاً واحداً'), findsNothing);
    expect(find.text('صنف أساسي بدون بديل'), findsNothing);
    await unmount(tester);
  });
}
