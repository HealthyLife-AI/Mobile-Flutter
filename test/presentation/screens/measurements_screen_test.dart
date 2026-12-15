import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/core/theme/app_theme.dart';
import 'package:healthylife_ai/presentation/screens/measurements_screen.dart';

import '../../helpers/app_font.dart';
import '../../helpers/app_providers.dart';
import '../../helpers/scripted_api.dart';

void main() {
  setUpAll(() async {
    expect(await loadAppFont(), isTrue);
  });

  testWidgets('only the patient\'s own reading can be deleted (7.3)', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 3200);
    addTearDown(tester.view.reset);
    final until = DateTime.now()
        .toUtc()
        .add(const Duration(days: 5))
        .toIso8601String();
    final api = ScriptedApi({
      'GET me/measurements': [
        {
          'id': 8,
          'recorded_at': '2026-10-01',
          'source': 'clinic-analyser',
          'weight_kg': 84,
          'deletable_until': null,
        },
        {
          'id': 9,
          'recorded_at': '2026-10-06',
          'source': 'self-reported',
          'weight_kg': 82.5,
          'deletable_until': until,
        },
      ],
      'DELETE me/measurements/9': null,
    });
    await tester.pumpWidget(
      appProviders(
        const MeasurementsScreen(),
        dependencies: AppDependencies.inMemory(api: api),
        theme: AppTheme.light,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final delete = find.byTooltip('حذف القراءة');
    expect(find.text('سجل القراءات'), findsOneWidget);
    expect(delete, findsOneWidget, reason: 'the clinic reading has none');

    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('حذف القراءة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(api.to('DELETE', 'me/measurements/9'), hasLength(1));
  });

  Future<void> open(WidgetTester tester, List<Object> readings) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 3200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appProviders(
        const MeasurementsScreen(),
        dependencies: AppDependencies.inMemory(
          api: ScriptedApi({'GET me/measurements': readings}),
        ),
        theme: AppTheme.light,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Map<String, Object?> reading(
    int id,
    String day,
    double weight, {
    double? waist,
  }) => {
    'id': id,
    'recorded_at': day,
    'source': 'self-reported',
    'weight_kg': weight,
    'waist_cm': waist,
  };

  testWidgets('the circumferences come first, with the day of the last one', (
    tester,
  ) async {
    await open(tester, [
      reading(1, '2026-10-01', 84, waist: 92),
      reading(2, '2026-10-08', 83, waist: 90),
    ]);
    final heading = find.text('قياسات الجسم');
    expect(heading, findsOneWidget);
    expect(find.textContaining('آخر تحديث'), findsOneWidget);
    expect(
      tester.getTopLeft(heading).dy,
      lessThan(tester.getTopLeft(find.text('التغيّر')).dy),
      reason: 'circumferences above the weight history',
    );
  });

  testWidgets('no entry button of its own, and no decorative lines', (
    tester,
  ) async {
    await open(tester, [reading(1, '2026-10-01', 84, waist: 92)]);
    expect(find.text('سجّل قياساتك اليومية'), findsNothing);
    expect(find.text('الالتزام بالتسجيل'), findsNothing);
    expect(find.text('خطوة مستمرة'), findsNothing);
    expect(find.textContaining('متزامنة'), findsNothing);
    expect(find.textContaining('التسجيل المنتظم'), findsNothing);
  });

  testWidgets('an unchanged circumference says 0 cm, not "steady"', (
    tester,
  ) async {
    await open(tester, [
      reading(1, '2026-10-01', 84, waist: 90),
      reading(2, '2026-10-08', 83.6, waist: 90),
    ]);
    expect(find.text('ثابت ومستقر'), findsNothing);
    expect(find.text('انسيابي ومستقر'), findsNothing);
    expect(find.text('0 سم'), findsOneWidget);
  });
}
