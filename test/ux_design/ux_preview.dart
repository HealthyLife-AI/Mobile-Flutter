// ignore_for_file: sort_child_properties_last
// DESIGN PREVIEW ONLY — test-only widgets that draw the proposed core-flow
// screens with the app's real theme tokens. Nothing here is wired into the
// app; it exists so the founder can approve the look before Phase 2.
import 'package:flutter/material.dart';
import 'package:healthylife_ai/core/theme/app_colors.dart';
import 'package:healthylife_ai/core/theme/app_text_styles.dart';

/// Language switch for the preview copy: `t(arabic, english)`.
class L {
  const L(this.ar);
  final bool ar;
  String t(String a, String e) => ar ? a : e;
}

// ---- tokens (proposed scale; colours are the existing brand ones) ----------
TextStyle _ts(double size, FontWeight w, [Color c = AppColors.textPrimary]) =>
    TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: size,
        fontWeight: w,
        height: 1.35,
        color: c);

TextStyle get display => _ts(32, FontWeight.w800);
TextStyle get title => _ts(22, FontWeight.w700);
TextStyle get section => _ts(18, FontWeight.w700);
TextStyle get body => _ts(16, FontWeight.w500);
TextStyle get secondary => _ts(14, FontWeight.w400, AppColors.textSecondary);
TextStyle get caption => _ts(13, FontWeight.w400, AppColors.textMuted);
TextStyle get badge => _ts(12, FontWeight.w600);

const _gutter = 16.0;
const _cardR = 20.0;

// ---- food visual system: tinted tile + rounded icon per shopping section ---
enum FoodKind { produce, protein, dairy, grains, legumes, oils, other }

({IconData icon, Color bg, Color fg}) _kind(FoodKind k) => switch (k) {
      FoodKind.produce => (
          icon: Icons.eco_rounded,
          bg: AppColors.mealSnackBg,
          fg: AppColors.mealSnackIcon
        ),
      FoodKind.protein => (
          icon: Icons.kebab_dining_rounded,
          bg: AppColors.accentOrangeBg,
          fg: AppColors.accentOrange
        ),
      FoodKind.dairy => (
          icon: Icons.egg_alt_rounded,
          bg: AppColors.accentBlueBg,
          fg: const Color(0xFF2B6CB0)
        ),
      FoodKind.grains => (
          icon: Icons.rice_bowl_rounded,
          bg: AppColors.warningBg,
          fg: const Color(0xFFB7791F)
        ),
      FoodKind.legumes => (
          icon: Icons.grain_rounded,
          bg: AppColors.accentPurpleBg,
          fg: AppColors.accentIndigo
        ),
      FoodKind.oils => (
          icon: Icons.water_drop_rounded,
          bg: AppColors.accentPinkBg,
          fg: const Color(0xFFD53F8C)
        ),
      FoodKind.other => (
          icon: Icons.restaurant_rounded,
          bg: AppColors.panel,
          fg: AppColors.primary
        ),
    };

class FoodTile extends StatelessWidget {
  const FoodTile(this.kind, {super.key, this.size = 48});
  final FoodKind kind;
  final double size;
  @override
  Widget build(BuildContext context) {
    final k = _kind(kind);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: k.bg, borderRadius: BorderRadius.circular(size * .3)),
      child: Icon(k.icon, color: k.fg, size: size * .5),
    );
  }
}

// ---- primitives ------------------------------------------------------------
class UxCard extends StatelessWidget {
  const UxCard({super.key, required this.child, this.padding = 16, this.tint});
  final Widget child;
  final double padding;
  final Color? tint;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: tint ?? Colors.white,
          borderRadius: BorderRadius.circular(_cardR),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0F0B2E30), blurRadius: 16, offset: Offset(0, 4))
          ],
        ),
        child: child,
      );
}

class Btn extends StatelessWidget {
  const Btn(this.label,
      {super.key, this.icon, this.tonal = false, this.height = 52, this.wide});
  final String label;
  final IconData? icon;
  final bool tonal;
  final double height;
  final bool? wide;
  @override
  Widget build(BuildContext context) {
    final fg = tonal ? AppColors.primaryInk : Colors.white;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: 8)],
        Text(label, style: _ts(16, FontWeight.w700, fg)),
      ],
    );
    return Container(
      height: height,
      width: (wide ?? !tonal) ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tonal ? AppColors.primaryTint : AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.bg = AppColors.panel, this.fg = AppColors.primaryInk});
  final String text;
  final Color bg, fg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: _ts(12, FontWeight.w600, fg)),
      );
}

// ---- the one meal unit used by Home, Today plan and the + sheet ------------
enum MealState { next, later, logged }

class MealLogCard extends StatelessWidget {
  const MealLogCard({
    super.key,
    required this.l,
    required this.name,
    required this.window,
    required this.kcal,
    required this.foods,
    required this.kind,
    required this.state,
    this.altCount = 0,
    this.loggedAt,
    this.compact = false,
  });
  final L l;
  final String name, window, foods;
  final int kcal;
  final FoodKind kind;
  final MealState state;
  final int altCount;
  final String? loggedAt;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final logged = state == MealState.logged;
    return UxCard(
      tint: logged ? AppColors.primarySoftBg : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FoodTile(kind),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: section),
                    Text('$window · ${l.t('$kcal سعرة', '$kcal kcal')}',
                        style: caption),
                  ],
                ),
              ),
              if (logged)
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.success, size: 26),
            ],
          ),
          const SizedBox(height: 10),
          Text(foods,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: secondary),
          if (!compact || !logged) const SizedBox(height: 14),
          if (logged)
            Row(children: [
              Text(l.t('سُجّلت $loggedAt', 'Logged $loggedAt'),
                  style: _ts(13, FontWeight.w600, AppColors.success)),
              const Spacer(),
              Text(l.t('تراجع', 'Undo'),
                  style: _ts(14, FontWeight.w700, AppColors.primaryInk)),
            ])
          else
            Row(children: [
              Expanded(
                child: Btn(l.t('سجّل', 'Log'),
                    tonal: state == MealState.later, height: 48, wide: true),
              ),
              if (altCount > 0) ...[
                const SizedBox(width: 10),
                Btn(l.t('بدّل', 'Swap'),
                    icon: Icons.swap_horiz_rounded,
                    tonal: true,
                    height: 48,
                    wide: false),
              ],
            ]),
        ],
      ),
    );
  }
}

/// Every macro number carries its label right next to it (B2: "16" was
/// read as carbs when it was fat).
Widget macroPills(L l, num p, num c, num f) {
  final g = l.t('غ', 'g');
  return Wrap(spacing: 6, runSpacing: 6, children: [
    Pill(l.t('بروتين $p $g', 'Protein $p $g')),
    Pill(l.t('كربوهيدرات $c $g', 'Carbs $c $g')),
    Pill(l.t('دهون $f $g', 'Fat $f $g')),
  ]);
}

/// The nutritionist stays visible: name, latest note, next appointment —
/// each line only when it exists.
Widget nutritionistRow(L l) => UxCard(
      padding: 14,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primaryTint,
              child: Text(l.t('س', 'S'),
                  style: _ts(16, FontWeight.w800, AppColors.primary))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('د. سارة', 'Dr Sara'), style: _ts(16, FontWeight.w700)),
              Text(l.t('أخصائية التغذية', 'Your nutritionist'), style: caption),
            ]),
          ),
          Icon(l.ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
              color: AppColors.iconMuted),
        ]),
        gap(10),
        Row(children: [
          const Icon(Icons.chat_bubble_outline_rounded,
              size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  l.t('أحسنت هذا الأسبوع. زِد الخضار في العشاء.',
                      'Well done this week. Add more vegetables at dinner.'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: secondary)),
        ]),
        gap(6),
        Row(children: [
          const Icon(Icons.event_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(l.t('موعدك: الأحد 14 ديسمبر · 5:00 م', 'Next: Sun 14 Dec · 5:00 pm'),
              style: secondary),
        ]),
      ]),
    );

// ---- chrome ----------------------------------------------------------------
class BottomNav extends StatelessWidget {
  const BottomNav(this.l, this.index, {super.key});
  final L l;
  final int index;
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_rounded, l.t('الرئيسية', 'Home')),
      (Icons.restaurant_menu_rounded, l.t('الخطة', 'Plan')),
      (Icons.show_chart_rounded, l.t('التقدم', 'Progress')),
      (Icons.person_rounded, l.t('حسابي', 'Me')),
    ];
    return Container(
      height: 68,
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x120B2E30), blurRadius: 16)],
      ),
      child: Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          // The one always-visible way to log: opens "ماذا أكلت؟".
          if (i == 2)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                      color: AppColors.primary, shape: BoxShape.circle),
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 30),
                ),
                Text(l.t('سجّل', 'Log'),
                    style: _ts(12, FontWeight.w700, AppColors.primary)),
              ]),
            ),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(items[i].$1,
                  size: 26,
                  color: i == index ? AppColors.primary : AppColors.iconMuted),
              Text(items[i].$2,
                  style: _ts(12, i == index ? FontWeight.w700 : FontWeight.w500,
                      i == index ? AppColors.primary : AppColors.textMuted)),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// Page scaffold: scrolling body, optional sticky bottom area.
class Page extends StatelessWidget {
  const Page({super.key, required this.children, this.bottom, this.appBar});
  final List<Widget> children;
  final Widget? bottom;
  final Widget? appBar;
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.background,
        child: Column(children: [
          if (appBar != null) appBar!,
          Expanded(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _gutter),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: children),
                ),
              ),
            ),
          ),
          if (bottom != null) bottom!,
        ]),
      );
}

Widget topBar(String text, {bool back = true, Widget? trailing}) => SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(children: [
          if (back)
            const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.arrow_back_rounded,
                    color: AppColors.textPrimary)),
          Expanded(child: Text(text, style: title)),
          if (trailing != null) trailing,
        ]),
      ),
    );

Widget stickyBar({required Widget child}) => Container(
      padding: const EdgeInsets.fromLTRB(_gutter, 12, _gutter, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x140B2E30), blurRadius: 20)],
      ),
      child: child,
    );

Widget gap(double h) => SizedBox(height: h);

// ---- screens ---------------------------------------------------------------
Widget homeScreen(L l) => Column(children: [
      Expanded(
        child: Page(children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 16),
              child: Row(children: [
                const CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primaryTint,
                    child: Icon(Icons.person_rounded, color: AppColors.primary)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.t('مساء الخير، عبد الرحمن', 'Good afternoon, Abdulrahman'),
                            style: section, maxLines: 1),
                        Text(l.t('الخميس 10 ديسمبر', 'Thursday, 10 December'),
                            style: caption),
                      ]),
                ),
                const Icon(Icons.notifications_none_rounded,
                    size: 28, color: AppColors.textPrimary),
              ]),
            ),
          ),
          UxCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('330', style: display),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(l.t('من 1,850 سعرة', 'of 1,850 kcal'), style: secondary),
                ),
                const Spacer(),
                Pill(l.t('1 من 4 وجبات', '1 of 4 meals')),
              ]),
              gap(10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(
                    value: .18,
                    minHeight: 8,
                    backgroundColor: AppColors.neutralTrack,
                    color: AppColors.primary),
              ),
            ]),
          ),
          gap(24),
          Text(l.t('التالي', 'Up next'), style: section),
          gap(10),
          MealLogCard(
              l: l,
              name: l.t('الغداء', 'Lunch'),
              window: '12:30',
              kcal: 446,
              foods: l.t('كبسة دجاج، سلطة خضراء', 'Chicken kabsa, green salad'),
              kind: FoodKind.protein,
              state: MealState.next,
              altCount: 2),
          gap(16),
          nutritionistRow(l),
          gap(24),
          Text(l.t('لاحقاً', 'Later'), style: section),
          gap(10),
          MealLogCard(
              l: l,
              name: l.t('العشاء', 'Dinner'),
              window: '19:30',
              kcal: 380,
              foods: l.t('زبادي، خيار، خبز أسمر', 'Yogurt, cucumber, brown bread'),
              kind: FoodKind.dairy,
              state: MealState.later,
              altCount: 1),
          gap(16),
          _otherRow(l),
        ]),
      ),
      BottomNav(l, 0),
    ]);

Widget _weekStrip(L l) {
  final days = l.ar
      ? ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج']
      : ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  return Row(children: [
    for (var i = 0; i < 7; i++)
      Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: i == 4 ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(children: [
            Text(days[i],
                style: _ts(12, FontWeight.w500,
                    i == 4 ? Colors.white70 : AppColors.textMuted)),
            Text('${6 + i}',
                style: _ts(16, FontWeight.w700,
                    i == 4 ? Colors.white : AppColors.textPrimary)),
          ]),
        ),
      ),
  ]);
}

Widget todayPlanScreen(L l) => Column(children: [
      Expanded(
        child: Page(
          appBar: topBar(l.t('خطة اليوم', "Today's plan"), back: false),
          children: [
            _weekStrip(l),
            gap(16),
            UxCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('1,850 سعرة', '1,850 kcal'), style: section),
                gap(8),
                macroPills(l, 120, 210, 58),
              ]),
            ),
            gap(16),
            MealLogCard(
                l: l,
                name: l.t('الفطور', 'Breakfast'),
                window: '08:00',
                kcal: 330,
                foods: l.t('بيض مسلوق، جبنة قريش', 'Boiled egg, cottage cheese'),
                kind: FoodKind.dairy,
                state: MealState.logged,
                loggedAt: '08:12',
                compact: true),
            gap(12),
            MealLogCard(
                l: l,
                name: l.t('الغداء', 'Lunch'),
                window: '12:30',
                kcal: 446,
                foods: l.t('كبسة دجاج، سلطة خضراء', 'Chicken kabsa, green salad'),
                kind: FoodKind.protein,
                state: MealState.next,
                altCount: 2),
            gap(12),
            MealLogCard(
                l: l,
                name: l.t('العشاء', 'Dinner'),
                window: '19:30',
                kcal: 380,
                foods: l.t('زبادي، خيار، خبز أسمر', 'Yogurt, cucumber, brown bread'),
                kind: FoodKind.dairy,
                state: MealState.later,
                altCount: 1),
          ],
        ),
      ),
      BottomNav(l, 1),
    ]);

Widget _otherRow(L l) => UxCard(
      padding: 14,
      child: Row(children: [
        const FoodTile(FoodKind.other),
        const SizedBox(width: 12),
        Expanded(
            child: Text(l.t('شيء آخر خارج الخطة', 'Something else, off-plan'),
                style: _ts(16, FontWeight.w700))),
        Icon(l.ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: AppColors.iconMuted),
      ]),
    );

Widget logSheetScreen(L l) => Stack(children: [
      Opacity(opacity: .5, child: homeScreen(l)),
      const ColoredBox(color: Color(0x990B2E30), child: SizedBox.expand()),
      Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          padding: const EdgeInsets.fromLTRB(_gutter, 10, _gutter, 24),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2))),
            gap(14),
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(l.t('ماذا أكلت؟', 'What did you eat?'), style: title)),
            gap(14),
            MealLogCard(
                l: l,
                name: l.t('الغداء', 'Lunch'),
                window: '12:30',
                kcal: 446,
                foods: l.t('كبسة دجاج، سلطة خضراء', 'Chicken kabsa, green salad'),
                kind: FoodKind.protein,
                state: MealState.next,
                altCount: 2),
            gap(10),
            MealLogCard(
                l: l,
                name: l.t('العشاء', 'Dinner'),
                window: '19:30',
                kcal: 380,
                foods: l.t('زبادي، خيار، خبز أسمر', 'Yogurt, cucumber, brown bread'),
                kind: FoodKind.dairy,
                state: MealState.later,
                altCount: 1),
            gap(10),
            _otherRow(l),
          ]),
        ),
      ),
    ]);

class _Choice extends StatelessWidget {
  const _Choice(this.l,
      {required this.name,
      required this.kind,
      required this.sub,
      required this.chips,
      required this.selected,
      this.original = false});
  final L l;
  final String name, sub;
  final FoodKind kind;
  final List<String> chips;
  final bool selected, original;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoftBg : Colors.white,
          borderRadius: BorderRadius.circular(18),
          // the only border in the system: the selected state
          border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2),
          boxShadow: selected
              ? null
              : const [
                  BoxShadow(
                      color: Color(0x0F0B2E30),
                      blurRadius: 12,
                      offset: Offset(0, 3))
                ],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FoodTile(kind),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(name, style: _ts(16, FontWeight.w700))),
                if (original) ...[
                  const SizedBox(width: 8),
                  Pill(l.t('من خطتك', 'Your plan')),
                ],
              ]),
              Text(sub, style: caption),
              if (chips.isNotEmpty) ...[
                gap(8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final c in chips)
                    Pill(c,
                        bg: (c.contains('+') || c.contains('أكثر'))
                            ? AppColors.successBg
                            : (c.contains('−') || c.contains('أقل'))
                                ? AppColors.warningBg
                                : AppColors.panel,
                        fg: (c.contains('+') || c.contains('أكثر'))
                            ? AppColors.success
                            : (c.contains('−') || c.contains('أقل'))
                                ? AppColors.warning
                                : AppColors.textSecondary),
                ]),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.iconMuted, size: 26),
        ]),
      );
}

Widget mealDetailsScreen(L l) {
  final g = l.t('غ', 'g');
  return Page(
    appBar: topBar(l.t('الغداء', 'Lunch')),
    children: [
      Text(l.t('اختر طبقك الرئيسي', 'Pick your main'), style: section),
      gap(10),
      _Choice(l,
          name: l.t('كبسة دجاج', 'Chicken kabsa'),
          kind: FoodKind.grains,
          sub: l.t('270 $g · 446 سعرة', '270 $g · 446 kcal'),
          chips: [
            l.t('بروتين 27 $g', 'Protein 27 $g'),
            l.t('كربوهيدرات 49 $g', 'Carbs 49 $g'),
            l.t('دهون 16 $g', 'Fat 16 $g'),
          ],
          selected: false,
          original: true),
      gap(10),
      _Choice(l,
          name: l.t('شيش طاووق', 'Shish tawook'),
          kind: FoodKind.protein,
          sub: l.t('270 $g · 446 سعرة', '270 $g · 446 kcal'),
          chips: [
            l.t('بروتين أكثر بـ 41 $g', 'Protein +41 $g'),
            l.t('كربوهيدرات أقل بـ 44 $g', 'Carbs −44 $g'),
          ],
          selected: true),
      gap(24),
      Text(l.t('معها', 'Served with'), style: section),
      gap(10),
      UxCard(
        padding: 14,
        child: Row(children: [
          const FoodTile(FoodKind.produce),
          const SizedBox(width: 12),
          Expanded(
              child: Text(l.t('سلطة خضراء', 'Green salad'),
                  style: _ts(16, FontWeight.w700))),
          Text(l.t('150 $g · 45 سعرة', '150 $g · 45 kcal'), style: caption),
        ]),
      ),
    ],
    bottom: stickyBar(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Text(l.t('491 سعرة', '491 kcal'), style: _ts(18, FontWeight.w800)),
          const SizedBox(width: 10),
          Expanded(child: macroPills(l, 70, 12, 17)),
        ]),
        gap(10),
        Btn(l.t('سجّل الغداء', 'Log lunch')),
      ]),
    ),
  );
}

Widget offPlanSearchScreen(L l) {
  Widget row(FoodKind k, String n, String sub) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: UxCard(
          padding: 12,
          child: Row(children: [
            FoodTile(k, size: 44),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(n, style: _ts(16, FontWeight.w700)),
                  Text(sub, style: caption),
                ])),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
              decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(999)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(l.t('الكمية', 'Amount'),
                    style: _ts(13, FontWeight.w700, AppColors.primaryInk)),
                Icon(
                    l.ar
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.primaryInk),
              ]),
            ),
          ]),
        ),
      );
  final k = l.t('سعرة / 100 غ', 'kcal / 100 g');
  return Page(
    appBar: topBar(l.t('أكلت شيئاً آخر', 'Add something else')),
    children: [
      Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.search_rounded, color: AppColors.iconMuted),
          const SizedBox(width: 10),
          Text(l.t('ابحث عن طعام', 'Search foods'),
              style: _ts(16, FontWeight.w400, AppColors.textMuted)),
        ]),
      ),
      gap(6),
      Text(l.t('اختر الطعام، ثم حدّد الكمية.', 'Pick a food, then set the amount.'),
          style: caption),
      gap(10),
      Wrap(spacing: 8, children: [
        Pill(l.t('الكل', 'All'), bg: AppColors.primary, fg: Colors.white),
        Pill(l.t('بروتين', 'Protein')),
        Pill(l.t('نشويات', 'Grains')),
        Pill(l.t('فواكه', 'Fruit')),
        Pill(l.t('ألبان', 'Dairy')),
      ]),
      gap(20),
      Text(l.t('أكلتها مؤخراً', 'Recent'), style: section),
      gap(10),
      row(FoodKind.produce, l.t('تفاح', 'Apple'), '52 $k'),
      row(FoodKind.dairy, l.t('لبن زبادي', 'Plain yogurt'), '61 $k'),
      row(FoodKind.grains, l.t('خبز أسمر', 'Brown bread'), '247 $k'),
      row(FoodKind.protein, l.t('صدر دجاج مشوي', 'Grilled chicken breast'), '165 $k'),
      gap(6),
      Center(
        child: Text(l.t('لم تجد الطعام؟ اطلب إضافته', "Can't find it? Request it"),
            style: _ts(15, FontWeight.w700, AppColors.primaryInk)),
      ),
    ],
  );
}

Widget quantityScreen(L l) {
  final g = l.t('غ', 'g');
  return Page(
    appBar: topBar(l.t('كم أكلت؟', 'How much?')),
    children: [
      Row(children: [
        const FoodTile(FoodKind.grains, size: 56),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.t('خبز أسمر', 'Brown bread'), style: title),
          Text(l.t('247 سعرة / 100 غ', '247 kcal / 100 g'), style: caption),
        ])),
      ]),
      gap(28),
      UxCard(
        padding: 20,
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.remove_circle_rounded,
                size: 48, color: AppColors.primary),
            const SizedBox(width: 24),
            Text('100', style: display),
            const SizedBox(width: 6),
            Text(g, style: section),
            const SizedBox(width: 24),
            const Icon(Icons.add_circle_rounded,
                size: 48, color: AppColors.primary),
          ]),
          gap(18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final v in ['50', '100', '150', '200'])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Pill('$v $g',
                    bg: v == '100' ? AppColors.primary : AppColors.panel,
                    fg: v == '100' ? Colors.white : AppColors.primaryInk),
              ),
          ]),
        ]),
      ),
      gap(16),
      Center(child: macroPills(l, 8, 41, 3)),
    ],
    bottom: stickyBar(child: Btn(l.t('سجّل · 247 سعرة', 'Log · 247 kcal'))),
  );
}

Widget successScreen(L l) => Stack(children: [
      Opacity(opacity: .55, child: homeScreen(l)),
      Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 84),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: Color(0x330B2E30), blurRadius: 30, offset: Offset(0, 8))
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                      color: AppColors.successBg, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded,
                      color: AppColors.success, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(l.t('تم تسجيل الغداء', 'Lunch logged'), style: section),
                      Text(l.t('كبسة دجاج، سلطة خضراء', 'Chicken kabsa, green salad'),
                          style: caption, maxLines: 1),
                    ])),
              ]),
              gap(14),
              Row(children: [
                Text(l.t('776 من 1,850 سعرة', '776 of 1,850 kcal'), style: secondary),
                const Spacer(),
                Text(l.t('2 من 4 وجبات', '2 of 4 meals'), style: caption),
              ]),
              gap(8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(
                    value: .42,
                    minHeight: 8,
                    backgroundColor: AppColors.neutralTrack,
                    color: AppColors.primary),
              ),
              gap(16),
              Row(children: [
                Btn(l.t('تراجع', 'Undo'), tonal: true, height: 46, wide: false),
                const SizedBox(width: 10),
                Expanded(child: Btn(l.t('تم', 'Done'), height: 46)),
              ]),
            ]),
          ),
        ),
      ),
    ]);

class _Line extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final pts = [82.0, 81.4, 81.0, 80.2, 79.6, 79.1, 78.4];
    const lo = 78.0, hi = 82.5;
    final p = Path();
    for (var i = 0; i < pts.length; i++) {
      final x = s.width * i / (pts.length - 1);
      final y = s.height * (1 - (pts[i] - lo) / (hi - lo));
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    c.drawPath(
        p,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    final last = Offset(s.width, s.height * (1 - (pts.last - lo) / (hi - lo)));
    c.drawCircle(last, 6, Paint()..color = AppColors.primary);
    c.drawCircle(last, 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Weight chart with its frame of reference: max/min values on the side,
/// first/last dates underneath. Time runs left → right in both languages,
/// like the app's existing charts, so the frame is laid out LTR.
Widget weightChart(L l) {
  final kg = l.t('كغ', 'kg');
  final dir = l.ar ? TextDirection.rtl : TextDirection.ltr;
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Column(children: [
      SizedBox(
        height: 120,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('82.0 $kg', style: caption, textDirection: dir),
                Text('78.4 $kg', style: caption, textDirection: dir),
              ]),
          const SizedBox(width: 10),
          Expanded(child: CustomPaint(painter: _Line())),
        ]),
      ),
      gap(6),
      Row(children: [
        const SizedBox(width: 60),
        Text(l.t('15 أكتوبر', '15 Oct'), style: caption, textDirection: dir),
        const Spacer(),
        Text(l.t('10 ديسمبر', '10 Dec'), style: caption, textDirection: dir),
      ]),
    ]),
  );
}

Widget _linkRow(L l, IconData icon, String text, {String? trailing}) => UxCard(
      padding: 14,
      child: Row(children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: _ts(16, FontWeight.w700))),
        if (trailing != null) Pill(trailing),
        Icon(l.ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: AppColors.iconMuted),
      ]),
    );

Widget progressScreen(L l) {
  final kg = l.t('كغ', 'kg');
  return Column(children: [
    Expanded(
      child: Page(
        appBar: topBar(l.t('التقدم', 'Progress'), back: false),
        children: [
          UxCard(
            padding: 20,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('وزنك الآن', 'Your weight'), style: caption),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('78.4', style: display),
                const SizedBox(width: 6),
                Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(kg, style: section)),
                const Spacer(),
                Pill(l.t('نزلت 3.6 $kg منذ البداية', 'Down 3.6 $kg since start'),
                    bg: AppColors.successBg, fg: AppColors.success),
              ]),
              gap(14),
              weightChart(l),
              gap(16),
              Btn(l.t('سجّل وزنك', 'Log your weight'),
                  icon: Icons.add_rounded),
            ]),
          ),
          gap(12),
          // The nutritionist's notes keep their entry point on Progress.
          _linkRow(l, Icons.chat_bubble_outline_rounded,
              l.t('ملاحظات أخصائيك', 'Notes from your nutritionist'),
              trailing: l.t('1 جديدة', '1 new')),
          gap(10),
          _linkRow(l, Icons.straighten_rounded,
              l.t('الوزن ومحيط الجسم', 'Weight & body measurements')),
        ],
      ),
    ),
    BottomNav(l, 2),
  ]);
}

Widget measurementsScreen(L l) {
  final kg = l.t('كغ', 'kg');
  final cm = l.t('سم', 'cm');
  Widget circ(String label, String v, String delta) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(child: Text(label, style: _ts(15, FontWeight.w600))),
          Text('$v $cm', style: _ts(16, FontWeight.w800)),
          const SizedBox(width: 12),
          SizedBox(
              width: 56,
              child: Text(delta,
                  textAlign: TextAlign.end,
                  textDirection: TextDirection.ltr,
                  style: _ts(14, FontWeight.w700, AppColors.success))),
        ]),
      );
  Widget row(String d, String w, String delta, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: UxCard(
          padding: 14,
          child: Row(children: [
            Expanded(child: Text(d, style: _ts(16, FontWeight.w600))),
            Text('$w $kg', style: _ts(16, FontWeight.w800)),
            const SizedBox(width: 12),
            SizedBox(
                width: 56,
                child: Text(delta,
                    textAlign: TextAlign.end,
                    textDirection: TextDirection.ltr,
                    style: _ts(14, FontWeight.w700, c))),
          ]),
        ),
      );
  return Page(
    appBar: topBar(l.t('الوزن ومحيط الجسم', 'Weight & body')),
    children: [
      Row(children: [
        Expanded(child: Text(l.t('محيط الجسم', 'Body circumference'), style: section)),
        Text(l.t('10 ديسمبر', '10 Dec'), style: caption),
      ]),
      gap(8),
      UxCard(
        padding: 14,
        child: Column(children: [
          circ(l.t('الخصر', 'Waist'), '92', '−2.0'),
          circ(l.t('الورك', 'Hip'), '104', '−1.5'),
          circ(l.t('الفخذ', 'Thigh'), '58', '−0.5'),
          circ(l.t('الذراع', 'Arm'), '31', '−0.5'),
        ]),
      ),
      gap(20),
      Text(l.t('الوزن', 'Weight'), style: section),
      gap(8),
      row(l.t('10 ديسمبر', '10 Dec'), '78.4', '−0.6', AppColors.success),
      row(l.t('3 ديسمبر', '3 Dec'), '79.0', '−0.5', AppColors.success),
      row(l.t('26 نوفمبر', '26 Nov'), '79.5', '−0.7', AppColors.success),
      row(l.t('19 نوفمبر', '19 Nov'), '80.2', '−0.8', AppColors.success),
      row(l.t('12 نوفمبر', '12 Nov'), '81.0', '+0.2', AppColors.warning),
    ],
  );
}
