import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife_ai/l10n/l10n.dart';

/// The copy sweep (design doc §7, PR 9d): short, plain wording, imperative
/// on buttons, no jargon, and never addressed to one gender. Each row is the
/// key, then its Arabic and English text as shown.
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  final rows = <(String, String, String, String, String)>[
    ('mealCardLogNow', ar.mealCardLogNow, 'سجّل', en.mealCardLogNow, 'Log'),
    (
      'mealDetailOriginalItem',
      ar.mealDetailOriginalItem,
      'من خطتك',
      en.mealDetailOriginalItem,
      'Your plan',
    ),
    (
      'mealCardNextCurrent',
      ar.mealCardNextCurrent,
      'التالي',
      en.mealCardNextCurrent,
      'Up next',
    ),
    (
      'mealCardScheduledLater',
      ar.mealCardScheduledLater,
      'لاحقاً',
      en.mealCardScheduledLater,
      'Later',
    ),
    (
      'mealCardLogged',
      ar.mealCardLogged,
      'سُجّلت',
      en.mealCardLogged,
      'Logged',
    ),
    (
      'homeHydrationTip',
      ar.homeHydrationTip,
      'اشرب كوبين من الماء قبل الوجبة.',
      en.homeHydrationTip,
      'Drink two glasses of water before a meal.',
    ),
    (
      'todayPlanKcalToday',
      ar.todayPlanKcalToday,
      'سعرة',
      en.todayPlanKcalToday,
      'kcal',
    ),
    (
      'todayPlanLoggedAt',
      ar.todayPlanLoggedAt('08:30'),
      'سُجّلت 08:30',
      en.todayPlanLoggedAt('08:30'),
      'Logged 08:30',
    ),
    (
      'todayPlanDeleteLog',
      ar.todayPlanDeleteLog,
      'احذف',
      en.todayPlanDeleteLog,
      'Delete',
    ),
    (
      'foodSearchHint',
      ar.foodSearchHint,
      'ابحث عن طعام',
      en.foodSearchHint,
      'Search foods',
    ),
    (
      'foodSearchNotFound',
      ar.foodSearchNotFound,
      'لم تجد الطعام؟ اطلب إضافته',
      en.foodSearchNotFound,
      'Can\'t find it? Request it',
    ),
    (
      'foodSearchSendItemNote',
      ar.foodSearchSendItemNote,
      'أرسل اسم الطعام أو صورته.',
      en.foodSearchSendItemNote,
      'Send the food\'s name or photo.',
    ),
    (
      'foodSearchRequestViaWhatsApp',
      ar.foodSearchRequestViaWhatsApp,
      'أرسل عبر واتساب',
      en.foodSearchRequestViaWhatsApp,
      'Send on WhatsApp',
    ),
    (
      'foodSearchManualEstimate',
      ar.foodSearchManualEstimate,
      'أدخل السعرات يدوياً',
      en.foodSearchManualEstimate,
      'Enter calories yourself',
    ),
    (
      'foodSearchFilterFruitVeg',
      ar.foodSearchFilterFruitVeg,
      'فواكه',
      en.foodSearchFilterFruitVeg,
      'Fruit',
    ),
    (
      'foodSearchFilterCarbsGrains',
      ar.foodSearchFilterCarbsGrains,
      'نشويات',
      en.foodSearchFilterCarbsGrains,
      'Grains',
    ),
    (
      'foodSearchFilterProteins',
      ar.foodSearchFilterProteins,
      'بروتين',
      en.foodSearchFilterProteins,
      'Protein',
    ),
    ('quantityGramsUnit', ar.quantityGramsUnit, 'غ', en.quantityGramsUnit, 'g'),
    (
      'quantityKcalPerGrams',
      ar.quantityKcalPerGrams(165, 100),
      '165 سعرة / 100 غ',
      en.quantityKcalPerGrams(165, 100),
      '165 kcal / 100 g',
    ),
    (
      'healthRecordCurrentGoal',
      ar.healthRecordCurrentGoal,
      'هدفك الآن',
      en.healthRecordCurrentGoal,
      'Your goal',
    ),
    (
      'aboutSessionAccountTitle',
      ar.aboutSessionAccountTitle,
      'حسابك',
      en.aboutSessionAccountTitle,
      'Your account',
    ),
    (
      'languageEffectTitle',
      ar.languageEffectTitle,
      'ماذا يتغير؟',
      en.languageEffectTitle,
      'What changes?',
    ),
    (
      'languageEffectBody',
      ar.languageEffectBody,
      'تتغير لغة التطبيق واتجاهه.',
      en.languageEffectBody,
      'The app\'s language and direction change.',
    ),
    (
      'logoutConfirmMessage',
      ar.logoutConfirmMessage,
      'سنُخرجك من هذا الجهاز بعد مزامنة آخر سجلاتك وقياساتك.',
      en.logoutConfirmMessage,
      'We\'ll sign you out of this device once your latest logs and measurements have synced.',
    ),
    (
      'aboutLogoutNote',
      ar.aboutLogoutNote,
      'تبقى سجلاتك وقياساتك محفوظة في حسابك.',
      en.aboutLogoutNote,
      'Your logs and measurements stay saved in your account.',
    ),
    (
      'errorStateDataSafeBody',
      ar.errorStateDataSafeBody,
      'سجلاتك وقياساتك محفوظة، ولم يتأثر شيء منها.',
      en.errorStateDataSafeBody,
      'Your logs and measurements are saved. Nothing was lost.',
    ),
    (
      'firstMeasurementBaselineSaved',
      ar.firstMeasurementBaselineSaved,
      'حُفظت نقطة البداية في ملفك.',
      en.firstMeasurementBaselineSaved,
      'Your starting point is saved.',
    ),
    (
      'homeSyncedItems',
      ar.homeSyncedItems(3),
      'تمت مزامنة 3 عنصر',
      en.homeSyncedItems(3),
      '3 items synced',
    ),
    (
      'passwordSaved',
      ar.passwordSaved,
      'حُفظت كلمة المرور',
      en.passwordSaved,
      'Password saved',
    ),
    (
      'passwordLogoutOthersNote',
      ar.passwordLogoutOthersNote,
      'بعد تغيير كلمة المرور، سنُخرجك من أجهزتك الأخرى.',
      en.passwordLogoutOthersNote,
      'After you change your password, we\'ll sign you out of your other devices.',
    ),
    (
      'passwordErrorMismatch',
      ar.passwordErrorMismatch,
      'كلمتا المرور غير متطابقتين',
      en.passwordErrorMismatch,
      'The passwords don\'t match',
    ),
    (
      'sessionEndedMessage',
      ar.sessionEndedMessage,
      'انتهت جلستك. سجّل الدخول مجدداً.',
      en.sessionEndedMessage,
      'Your session has ended. Sign in again.',
    ),
    (
      'notificationSettingsPermissionOff',
      ar.notificationSettingsPermissionOff,
      'الإشعارات متوقفة من إعدادات جهازك. فعّلها من الإعدادات لتصلك التذكيرات.',
      en.notificationSettingsPermissionOff,
      'Notifications are off in your phone\'s settings. Turn them on there to get reminders.',
    ),
    (
      'guideIntro',
      ar.guideIntro,
      'تبيّن الرسوم أين تضع شريط القياس لتكون قراءاتك دقيقة.',
      en.guideIntro,
      'The pictures show where to place the tape, so your readings are accurate.',
    ),
    (
      'onboardingNotificationsIntro',
      ar.onboardingNotificationsIntro,
      'فعّل الإشعارات لتصلك تذكيرات الوجبات وملاحظات أخصائيك.',
      en.onboardingNotificationsIntro,
      'Turn on notifications to get meal reminders and notes from your nutritionist.',
    ),
    (
      'offlinePanelNotesDesc',
      ar.offlinePanelNotesDesc,
      'تُرسل عند عودة الاتصال',
      en.offlinePanelNotesDesc,
      'Sent when you\'re back online',
    ),
    (
      'offlineBannerUpdating',
      ar.offlineBannerUpdating,
      'نحدّث سجلاتك الآن',
      en.offlineBannerUpdating,
      'Updating your records',
    ),
    (
      'planPreparingTeamAvailable',
      ar.planPreparingTeamAvailable,
      'فريقنا وأخصائي التغذية هنا للمساعدة',
      en.planPreparingTeamAvailable,
      'Our team and your nutritionist are here to help',
    ),
    (
      'dailyLogFlexibilityNote',
      ar.dailyLogFlexibilityNote,
      'سجّل ما أكلته كما هو؛ هذا ما يساعد أخصائيك.',
      en.dailyLogFlexibilityNote,
      'Log what you ate as it was. That\'s what helps your nutritionist.',
    ),
  ];

  for (final (key, arText, arWant, enText, enWant) in rows) {
    test('$key reads plainly', () {
      expect(arText, arWant);
      expect(enText, enWant);
    });
  }

  /// A string nobody shows is a string nobody reviews. Every key in the
  /// Arabic file is used somewhere in lib.
  test('every string in the ARB files is used in the app', () {
    final keys =
        (jsonDecode(File('lib/l10n/app_ar.arb').readAsStringSync())
                as Map<String, dynamic>)
            .keys
            .where((k) => !k.startsWith('@'));
    final source = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) => f.path.endsWith('.dart') && !f.path.contains('l10n/generated'),
        )
        .map((f) => f.readAsStringSync())
        .join('\n');
    final unused = [
      for (final key in keys)
        if (!RegExp('\\b$key\\b').hasMatch(source)) key,
    ];
    expect(unused, isEmpty);
  });

  /// One spelling of the weight unit: «كغ» in Arabic, "kg" in English. The
  /// card used to show «كجم» beside a «كغ» line.
  test('the weight unit is «كغ» and "kg" everywhere', () {
    Map<String, dynamic> read(String locale) =>
        jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
            as Map<String, dynamic>;
    List<String> offenders(String locale, RegExp other) => [
      for (final entry in read(locale).entries)
        if (entry.value is String && other.hasMatch(entry.value as String))
          entry.key,
    ];

    expect(offenders('ar', RegExp('كجم|كلغ|كيلوجرام|كيلوغرام')), isEmpty);
    expect(offenders('en', RegExp(r'\b(Kg|KG|kgs|kilograms?)\b')), isEmpty);
  });
}

