// "Before" pictures for the core-flow redesign (docs/ux/core-flow-redesign.md):
// the CURRENT screens of the logging loop, in Arabic then English, at 360x800
// and 412x915, rendered by the same pipeline as the "after" previews.
//
//   flutter test --run-skipped --tags golden --update-goldens test/ux_design/before_goldens_test.dart
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/config/app_version.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/domain/entities/meal_entities.dart';
import 'package:healthylife_ai/presentation/app_shell.dart';
import 'package:healthylife_ai/presentation/screens/food_search_screen.dart';
import 'package:healthylife_ai/presentation/screens/meal_log_success_screen.dart';
import 'package:healthylife_ai/presentation/screens/measurements_screen.dart';
import 'package:healthylife_ai/presentation/screens/quantity_selector_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/app_font.dart';
import '../helpers/screen_fixtures.dart';

Future<void> _shot(
  WidgetTester tester,
  String name,
  Size size,
  String lang,
  Widget Function(AppDependencies deps) screen, {
  Future<void> Function(WidgetTester tester)? act,
}) async {
  final key = await pumpScreen(tester, size, screen,
      act: act, locale: Locale(lang));
  final tag = '${size.width.toInt()}x${size.height.toInt()}';
  await expectLater(find.byKey(key),
      matchesGoldenFile('goldens/before/${name}_${lang}_$tag.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await loadAppFont(), isTrue);
    await loadMaterialIcons();
    PackageInfo.setMockInitialValues(
      appName: 'HealthyLife',
      packageName: 'ai.healthylife.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  setUp(AppVersion.reset);

  for (final lang in const ['ar', 'en']) {
    final ar = lang == 'ar';
    for (final size in const [Size(360, 800), Size(412, 915)]) {
      final t = '$lang ${size.width.toInt()}';
      testWidgets(
          'home $t',
          (tester) =>
              _shot(tester, '01_home', size, lang, (_) => const AppShell()));
      testWidgets(
          'today plan $t',
          (tester) => _shot(tester, '02_today_plan', size, lang,
                  (_) => const AppShell(), act: (tester) async {
                await tester.tap(find.byIcon(Icons.event_note_rounded).first,
                    warnIfMissed: false);
              }));
      testWidgets(
          'log sheet $t',
          (tester) => _shot(tester, '03_log_sheet', size, lang,
                  (_) => const AppShell(), act: (tester) async {
                await tester.tap(find.byIcon(Icons.add_rounded).first);
              }));
      testWidgets(
          'log sheet, lunch $t',
          (tester) => _shot(tester, '03b_log_sheet_lunch', size, lang,
                  (_) => const AppShell(), act: (tester) async {
                await tester.tap(find.byIcon(Icons.add_rounded).first);
                for (var i = 0; i < 6; i++) {
                  await tester.pump(const Duration(milliseconds: 150));
                }
                await tester.tap(find.textContaining('422').first,
                    warnIfMissed: false);
              }));
      testWidgets(
          'meal details $t',
          (tester) => _shot(tester, '04_meal_details', size, lang,
                  (_) => const AppShell(), act: (tester) async {
                final name = ar ? 'الفطور' : 'Breakfast';
                await tester.ensureVisible(find.text(name).last);
                await tester.pump(const Duration(milliseconds: 300));
                await tester.tap(find.text(name).last, warnIfMissed: false);
              }));
      testWidgets(
          'off-plan search $t',
          (tester) => _shot(
                  tester, '05_offplan_search', size, lang,
                  (_) => const FoodSearchScreen(), act: (tester) async {
                await tester.enterText(find.byType(TextField).first, 'دجاج');
                await tester.pump(const Duration(milliseconds: 600));
              }));
      testWidgets(
          'quantity $t',
          (tester) => _shot(
              tester,
              '06_quantity',
              size,
              lang,
              (_) => const QuantitySelectorScreen(
                  food: SearchableFood(
                      id: 7,
                      name: 'صدر دجاج مشوي',
                      caloriesPer100g: 165,
                      macro: 'protein'))));
      testWidgets(
          'success $t',
          (tester) => _shot(
              tester,
              '07_success',
              size,
              lang,
              (_) => MealLogSuccessScreen(
                    autoReturnAfter: null,
                    mealsLogged: 1,
                    mealsPlanned: 4,
                    proteinGrams: 20,
                    carbsGrams: 30,
                    fatGrams: 12,
                    entry: MealLogEntry(
                        id: '1',
                        name: ar ? 'الفطور' : 'Breakfast',
                        calories: 330,
                        grams: 160,
                        loggedAt: DateTime(2026, 11, 13, 8, 15),
                        isOffPlan: false),
                  )));
      testWidgets(
          'progress $t',
          (tester) => _shot(tester, '08_progress', size, lang,
                  (_) => const AppShell(), act: (tester) async {
                await tester.tap(find.byIcon(Icons.insights_rounded).first,
                    warnIfMissed: false);
              }));
      testWidgets(
          'measurements $t',
          (tester) => _shot(tester, '09_measurements', size, lang,
              (_) => const MeasurementsScreen()));
    }
  }
}
