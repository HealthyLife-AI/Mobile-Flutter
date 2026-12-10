// "After" pictures: the PROPOSED core-flow screens (design preview widgets in
// ux_preview.dart, not wired into the app), Arabic then English, 360x800 and
// 412x915.
//
//   flutter test --run-skipped --tags golden --update-goldens test/ux_design/ux_goldens_test.dart
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/theme/app_theme.dart';

import '../helpers/app_font.dart';
import '../helpers/localized_app.dart';
import '../helpers/screen_fixtures.dart' show loadMaterialIcons;
import 'ux_preview.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await loadAppFont(), isTrue);
    await loadMaterialIcons();
  });

  final screens = <String, Widget Function(L)>{
    '01_home': homeScreen,
    '02_today_plan': todayPlanScreen,
    '03_log_sheet': logSheetScreen,
    '04_meal_details': mealDetailsScreen,
    '05_offplan_search': offPlanSearchScreen,
    '06_quantity': quantityScreen,
    '07_success': successScreen,
    '08_progress': progressScreen,
    '09_measurements': measurementsScreen,
  };

  for (final lang in const ['ar', 'en']) {
    for (final size in const [Size(360, 800), Size(412, 915)]) {
      for (final e in screens.entries) {
        testWidgets('after ${e.key} $lang ${size.width.toInt()}', (tester) async {
          tester.view.devicePixelRatio = 2;
          tester.view.physicalSize = size * 2;
          addTearDown(tester.view.reset);
          final key = GlobalKey();
          await tester.pumpWidget(localizedApp(
            locale: Locale(lang),
            theme: AppTheme.light,
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: RepaintBoundary(key: key, child: e.value(L(lang == 'ar'))),
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
          final tag = '${size.width.toInt()}x${size.height.toInt()}';
          await expectLater(find.byKey(key),
              matchesGoldenFile('goldens/after/${e.key}_${lang}_$tag.png'));
        });
      }
    }
  }
}
