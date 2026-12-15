// Screenshots of the main screens, in Arabic with the app's Cairo font, at
// 360x800 and 412x915. They are the before/after pictures of a UI change:
// regenerate them in the pull request that changes a screen, and the image
// diff shows what changed.
//
//   flutter test --tags golden --update-goldens test/goldens
//
// Every shot runs on one pinned day (test/helpers/pinned_day.dart), so the
// pictures are the same on any day and every test run compares them.
@Tags(['golden'])
library;

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/core/config/app_version.dart';
import 'package:healthylife_ai/core/di/app_dependencies.dart';
import 'package:healthylife_ai/domain/entities/meal_entities.dart';
import 'package:healthylife_ai/presentation/app_shell.dart';
import 'package:healthylife_ai/presentation/screens/food_search_screen.dart';
import 'package:healthylife_ai/presentation/screens/login_screen.dart';
import 'package:healthylife_ai/presentation/screens/measurements_screen.dart';
import 'package:healthylife_ai/presentation/screens/new_measurement_screen.dart';
import 'package:healthylife_ai/presentation/screens/notifications_center_screen.dart';
import 'package:healthylife_ai/presentation/screens/onboarding_health_screen.dart';
import 'package:healthylife_ai/presentation/screens/quantity_selector_screen.dart';
import 'package:healthylife_ai/presentation/screens/quick_request_screen.dart';
import 'package:healthylife_ai/presentation/screens/schedule_calls_screen.dart';
import 'package:healthylife_ai/presentation/screens/weekly_plan_screen.dart';
import 'package:healthylife_ai/presentation/screens/health_record_screen.dart';
import 'package:healthylife_ai/presentation/screens/about_app_screen.dart';
import 'package:healthylife_ai/presentation/screens/language_settings_screen.dart';
import 'package:healthylife_ai/presentation/screens/onboarding_measurements_screen.dart';
import 'package:healthylife_ai/presentation/screens/plan_preparing_screen.dart';
import 'package:healthylife_ai/core/errors/failure.dart';
import 'package:healthylife_ai/presentation/widgets/app_header_bar.dart';
import 'package:healthylife_ai/presentation/widgets/load_error_view.dart';
import 'package:healthylife_ai/presentation/widgets/state_views.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/app_font.dart';
import '../helpers/pinned_day.dart';
import '../helpers/screen_fixtures.dart';
import '../helpers/scripted_api.dart';

Future<void> _shot(
  WidgetTester tester,
  String name,
  Size size,
  Widget Function(AppDependencies deps) screen, {
  Future<void> Function(WidgetTester tester)? act,
  bool signedIn = true,
  Map<String, Object?> Function(Map<String, Object?>)? routes,
}) =>
    atPinnedDay(() async {
      final key = await pumpScreen(tester, size, screen,
          act: act, signedIn: signedIn, routes: routes);
      final tag = '${size.width.toInt()}x${size.height.toInt()}';
      await expectLater(
          find.byKey(key), matchesGoldenFile('screens/${name}_$tag.png'));
      // Unmount so timers are disposed.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await loadAppFont(), isTrue);
    await loadMaterialIcons();
    // The version a build shows; the platform has none in a test.
    PackageInfo.setMockInitialValues(
      appName: 'HealthyLife',
      packageName: 'ai.healthylife.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  setUp(AppVersion.reset);

  for (final size in const [Size(360, 800), Size(412, 915)]) {
    final t = '${size.width.toInt()}';
    testWidgets(
        'login $t',
        (tester) => _shot(tester, '01_login', size, (_) => const LoginScreen(),
            signedIn: false));
    testWidgets('home $t',
        (tester) => _shot(tester, '02_home', size, (_) => const AppShell()));
    testWidgets(
        'today plan $t',
        (tester) =>
            _shot(tester, '03_today_plan', size, (_) => const AppShell(),
                act: (tester) async {
              await tester.tap(find.byIcon(Icons.event_note_rounded).first,
                  warnIfMissed: false);
            }));
    testWidgets(
        'weekly plan $t',
        (tester) => _shot(
            tester, '04_weekly_plan', size, (_) => const WeeklyPlanScreen()));
    testWidgets(
        'log meal sheet $t',
        (tester) =>
            _shot(tester, '05_log_meal_sheet', size, (_) => const AppShell(),
                act: (tester) async {
              // The + button of the shell opens the sheet over Home.
              await tester.tap(find.byIcon(Icons.add_rounded).first);
            }));
    testWidgets(
        'meal detail $t',
        (tester) =>
            _shot(tester, '06_home_meals', size, (_) => const AppShell(),
                act: (tester) async {
              await tester.ensureVisible(find.text('الفطور').last);
              await tester.pump(const Duration(milliseconds: 300));
              await tester.tap(find.text('الفطور').last, warnIfMissed: false);
            }));
    testWidgets(
        'meal logged $t',
        (tester) =>
            _shot(tester, '06b_meal_logged', size, (_) => const AppShell(),
                routes: (base) => {
                      ...base,
                      'POST me/meal-logs': (SentRequest _) => _savedLog(),
                    },
                act: (tester) async {
                  // «سجّل» on the next meal: the confirmation card over Home.
                  await tester.tap(find.text('سجّل').first);
                }));
    testWidgets(
        'food search $t',
        (tester) => _shot(
                tester, '07_food_search', size, (_) => const FoodSearchScreen(),
                act: (tester) async {
              await tester.enterText(find.byType(TextField).first, 'دجاج');
              await tester.pump(const Duration(milliseconds: 600));
            }));
    testWidgets('food search, recent foods $t', (tester) {
      late AppDependencies deps;
      return _shot(
          tester,
          '07b_food_search_recent',
          size,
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
            // Two foods logged from search, the last one twice.
            for (final food in const [
              SearchableFood(
                  name: 'صدر دجاج مشوي',
                  caloriesPer100g: 165,
                  macro: 'protein',
                  category: 'cookedProtein',
                  id: 1),
              SearchableFood(
                  name: 'شوفان',
                  caloriesPer100g: 389,
                  macro: 'carb',
                  category: 'carb',
                  id: 4),
              SearchableFood(
                  name: 'شوفان',
                  caloriesPer100g: 389,
                  macro: 'carb',
                  category: 'carb',
                  id: 4),
            ]) {
              unawaited(deps.mealLog.logFood(food, grams: 100));
              for (var i = 0; i < 3; i++) {
                await tester.runAsync(() =>
                    Future<void>.delayed(const Duration(milliseconds: 5)));
                await tester.pump(const Duration(minutes: 1));
              }
            }
            await tester.tap(find.text('open'));
          });
    });
    testWidgets(
        'quantity $t',
        (tester) => _shot(
            tester,
            '08_quantity',
            size,
            (_) => const QuantitySelectorScreen(
                food: SearchableFood(
                    id: 7,
                    name: 'صدر دجاج مشوي',
                    caloriesPer100g: 165,
                    macro: 'protein',
                    proteinPer100g: 31,
                    carbsPer100g: 0,
                    fatPer100g: 3.6))));
    testWidgets(
        'progress $t',
        (tester) => _shot(tester, '09_progress', size, (_) => const AppShell(),
                act: (tester) async {
              await tester.tap(find.byIcon(Icons.insights_rounded).first,
                  warnIfMissed: false);
            }));
    testWidgets(
        'measurements $t',
        (tester) => _shot(tester, '10_measurements', size,
            (_) => const MeasurementsScreen()));
    testWidgets(
        'new measurement $t',
        (tester) => _shot(tester, '11_new_measurement', size,
            (_) => const MeasurementEntryScreen()));
    testWidgets(
        'profile $t',
        (tester) => _shot(tester, '12_profile', size, (_) => const AppShell(),
                act: (tester) async {
              await tester.tap(find.byIcon(Icons.person_rounded).first,
                  warnIfMissed: false);
            }));
    testWidgets(
        'notifications $t',
        (tester) => _shot(tester, '13_notifications', size,
            (_) => const NotificationsCenterScreen()));
    testWidgets(
        'appointments $t',
        (tester) => _shot(tester, '14_appointments', size,
            (_) => const ScheduleCallsScreen()));
    testWidgets(
        'quick request $t',
        (tester) => _shot(tester, '15_quick_request', size,
            (_) => const QuickRequestScreen()));
    testWidgets(
        'onboarding health $t',
        (tester) => _shot(tester, '16_onboarding_health', size,
            (_) => const OnboardingHealthScreen()));
    testWidgets(
        'health record $t',
        (tester) => _shot(tester, '17_health_record', size,
            (_) => const HealthRecordScreen()));
    testWidgets(
        'plan preparing $t',
        (tester) => _shot(tester, '21_plan_preparing', size,
            (_) => const PlanPreparingScreen(),
            act: _scrollToEnd));
    testWidgets(
        'language $t',
        (tester) => _shot(
            tester, '22_language', size, (_) => const LanguageSettingsScreen(),
            act: _scrollToEnd));
    testWidgets(
        'about $t',
        (tester) => _shot(
            tester, '23_about', size, (_) => const AboutAppScreen(),
            act: _scrollToEnd));
    testWidgets(
        'onboarding measurements $t',
        (tester) => _shot(tester, '24_onboarding_measurements', size,
            (_) => const OnboardingMeasurementsScreen()));
    testWidgets(
        'state loading $t',
        (tester) => _shot(
            tester,
            '18_state_loading',
            size,
            (_) => const Scaffold(
                appBar: AppHeaderBar(title: 'الإشعارات'), body: ListSkeleton()),
            signedIn: false));
    testWidgets(
        'state offline $t',
        (tester) => _shot(
            tester,
            '19_state_offline',
            size,
            (_) => Scaffold(
                appBar: const AppHeaderBar(title: 'الإشعارات'),
                body: LoadErrorView(
                    failure: const NetworkFailure(), onRetry: () {})),
            signedIn: false));
    testWidgets(
        'state empty $t',
        (tester) => _shot(
            tester,
            '20_state_empty',
            size,
            (_) => const Scaffold(
                appBar: AppHeaderBar(title: 'طلباتي'),
                body: EmptyState(
                    title: 'لا توجد طلبات',
                    message: 'ستظهر هنا طلباتك وردود أخصائيك.',
                    icon: Icons.mark_email_unread_outlined,
                    actionLabel: 'طلب جديد',
                    onAction: _noop)),
            signedIn: false));
  }
}

void _noop() {}

/// Scrolls to the end, where the lines the shot is about sit.
Future<void> _scrollToEnd(WidgetTester tester) =>
    tester.drag(find.byType(Scrollable).first, const Offset(0, -4000),
        warnIfMissed: false);

/// A planned breakfast item as the server returns it once logged.
Map<String, Object?> _savedLog() => {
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
      'logged_at': clock.now().toUtc().toIso8601String(),
      'editable_until':
          clock.now().add(const Duration(hours: 24)).toUtc().toIso8601String(),
    };
