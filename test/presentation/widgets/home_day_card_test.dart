import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/theme/app_colors.dart';
import 'package:healthylife_ai/l10n/l10n.dart';
import 'package:healthylife_ai/presentation/screens/home_dashboard_screen.dart';
import 'package:healthylife_ai/presentation/widgets/home_day.dart';

import '../../helpers/app_font.dart';
import '../../helpers/screen_fixtures.dart';

/// The day at a glance is one compact, light summary: calories against the
/// target with a bar, and the meals logged out of the day's, in words.
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() async {
    expect(await loadAppFont(), isTrue);
  });

  testWidgets('a light card with a calorie bar and «0 من 4 وجبات مسجلة»',
      (tester) async {
    await pumpScreen(
        tester, const Size(360, 800), (_) => const HomeDashboardScreen());
    final card = find.byType(HomeDayCard);
    expect(card, findsOneWidget);

    final box = tester.widget<Container>(
        find.descendant(of: card, matching: find.byType(Container)).first);
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.gradient, isNull, reason: 'no dark hero');
    expect(decoration.color, AppColors.surface);

    final bar = tester.widget<LinearProgressIndicator>(find.descendant(
        of: card, matching: find.byType(LinearProgressIndicator)));
    expect(bar.value, 0);
    expect(
        find.descendant(
            of: card, matching: find.text(ar.homeMealsLogged('0', '4'))),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
