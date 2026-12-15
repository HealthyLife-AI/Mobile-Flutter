import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/core/theme/app_colors.dart';
import 'package:healthylife_ai/core/theme/app_theme.dart';
import 'package:healthylife_ai/presentation/screens/meal_detail_screen.dart';

import '../../helpers/app_font.dart';
import '../../helpers/app_providers.dart';
import '../../helpers/sample_meal_plan.dart';

/// Picking an alternative in a single-choice group switches the selection
/// at once: there is never a frame in which two items of one group look
/// selected, and the tap feedback stays inside the tapped card.
void main() {
  setUpAll(() async => expect(await loadAppFont(), isTrue));

  Future<void> pumpLunch(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    final deps = AppDependencies.inMemory(
        mealPlanSource: FakeMealPlanSource(samplePlanJson()));
    await tester.pumpWidget(appProviders(MealDetailScreen(meal: sampleLunch()),
        dependencies: deps, theme: AppTheme.light));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 600));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  /// The option's name inside its tappable card (the group header repeats
  /// the planned item's name outside any card).
  Finder optionName(String name) =>
      find.descendant(of: find.byType(InkWell), matching: find.text(name));

  /// The card an option is drawn on: the nearest [Material] above its name.
  Material cardOf(WidgetTester tester, String name) =>
      tester.widget<Material>(find
          .ancestor(of: optionName(name), matching: find.byType(Material))
          .first);

  final checks = find.byIcon(Icons.check_rounded);

  testWidgets('one frame after the tap only the new item is selected',
      (tester) async {
    await pumpLunch(tester);
    // One check per group with a choice (chicken/fish, rice/sweet potato),
    // plus any check drawn elsewhere on the screen.
    final before = checks.evaluate().length;

    await tester.tap(find.text('سمك فيليه'));
    await tester.pump(); // a single frame: no transition in between

    expect(checks, findsNWidgets(before),
        reason: 'the old check must not linger while the new one appears');
    expect(cardOf(tester, 'سمك فيليه').color, AppColors.panel);
    expect(cardOf(tester, 'صدر دجاج مشوي').color, AppColors.surface);

    // And it stays that way: nothing settles into place afterwards.
    await tester.pump(const Duration(milliseconds: 120));
    expect(checks, findsNWidgets(before));
    await unmount(tester);
  });

  testWidgets('the tap feedback is clipped to the card', (tester) async {
    await pumpLunch(tester);
    final card = cardOf(tester, 'سمك فيليه');
    expect(card.clipBehavior, isNot(Clip.none));
    expect(card.shape, isA<RoundedRectangleBorder>());
    final ink = tester.widget<InkWell>(find
        .ancestor(of: optionName('سمك فيليه'), matching: find.byType(InkWell))
        .first);
    expect(ink.onTap, isNotNull);
    await unmount(tester);
  });
}
