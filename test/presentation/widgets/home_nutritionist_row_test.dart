import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/l10n/l10n.dart';
import 'package:healthylife_ai/presentation/screens/home_dashboard_screen.dart';
import 'package:healthylife_ai/presentation/screens/reviews_screen.dart';
import 'package:healthylife_ai/presentation/widgets/home_day.dart';
import 'package:healthylife_ai/presentation/widgets/home_nutritionist_row.dart';

import '../../helpers/app_font.dart';
import '../../helpers/screen_fixtures.dart';

/// Home keeps the nutritionist in view: one compact row under the next meal
/// with their name, their latest note and the next appointment, each line
/// only when it exists, and nothing at all when none does.
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  const name = 'د. فاطمة الزهراء عبد الرحمن';
  const note = 'التزام رائع بوجبة الفطور هذا الأسبوع.';

  setUpAll(() async {
    expect(await loadAppFont(), isTrue);
  });

  Map<String, Object?> appointment() => {
        'id': 3,
        'type': 'follow_up',
        'channel': 'whatsapp',
        'starts_at': DateTime.now()
            .add(const Duration(days: 3))
            .toUtc()
            .toIso8601String(),
        'status': 'booked',
      };

  Future<void> open(WidgetTester tester,
      Map<String, Object?> Function(Map<String, Object?>) routes) async {
    await pumpScreen(
        tester, const Size(390, 2400), (_) => const HomeDashboardScreen(),
        routes: routes);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  final row = find.byKey(HomeNutritionistRow.cardKey);

  testWidgets('shows the name, the latest note and the next appointment',
      (tester) async {
    await open(
        tester,
        (base) => {
              ...base,
              'GET me/appointments': [appointment()]
            });

    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.text(name)), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text(note)), findsOneWidget);
    expect(
        find.descendant(of: row, matching: find.textContaining('موعدك القادم')),
        findsOneWidget);
    await unmount(tester);
  });

  testWidgets('sits right under the next meal', (tester) async {
    await open(tester, (base) => base);
    final next = find.byWidgetPredicate((w) => w is HomeMealTile && w.isNext);
    final later = find.byWidgetPredicate((w) =>
        w is HomeMealTile && !w.isNext && w.meal.name == ar.mealTypeLunch);
    expect(
        tester.getTopLeft(row).dy, greaterThan(tester.getBottomLeft(next).dy));
    expect(tester.getBottomLeft(row).dy, lessThan(tester.getTopLeft(later).dy));
    await unmount(tester);
  });

  testWidgets('a line without data is left out', (tester) async {
    // No appointment booked (the fixture has none).
    await open(tester, (base) => base);
    expect(find.descendant(of: row, matching: find.text(note)), findsOneWidget);
    expect(find.textContaining('موعدك القادم'), findsNothing);
    await unmount(tester);
  });

  testWidgets('with no name, note or appointment there is no row',
      (tester) async {
    await open(
        tester,
        (base) => {
              ...base,
              'GET me/reviews': <Object>[],
              'GET me/appointments': <Object>[],
            }..remove('GET me/nutritionist'));
    expect(row, findsNothing);
    await unmount(tester);
  });

  testWidgets('a tap opens the nutritionist\'s notes', (tester) async {
    await open(tester, (base) => base);
    await tester.tap(row);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(ReviewsScreen), findsOneWidget);
    await unmount(tester);
  });
}
