import '../widgets/spec_ui.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_text_styles.dart';
import '../../domain/entities/meal_entities.dart';
import '../../domain/entities/meal_plan_entities.dart';
import '../../core/di/app_dependencies.dart';
import '../bloc/meal_log/meal_log_cubit.dart';
import '../bloc/nutritionist/nutritionist_cubit.dart';
import '../meal_plan_view.dart';
import '../widgets/load_error_view.dart';
import '../widgets/meal_logged_snack.dart';
import '../widgets/app_header_bar.dart';

import '../../l10n/l10n.dart';

/// تفاصيل الوجبة — شريط الوجبة الحالية، بطاقة الاستبدال الذكي، بطاقة السعرات
/// والماكروز، ثم مجموعات المكونات والبدائل، وزر التسجيل.
///
/// الأنيميشن: ظهور متتابع للبطاقات، عدّاد سعرات يتحدّث مباشرة عند تبديل
/// صنف، لهب نابض، نقطة نبض، موجة عند الاختيار، قفل يهتزّ، وزر تسجيل بلمعة.
class MealDetailScreen extends StatefulWidget {
  /// The «سجّل {meal}» button in the bar under the choices.
  static const logButtonKey = ValueKey('meal-detail-log');

  final Meal meal;
  const MealDetailScreen({super.key, required this.meal});

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen>
    with TickerProviderStateMixin {
  // مفتاح المجموعة = ترتيبها، والقيمة = فهرس الخيار المحدد (الافتراضي 0 =
  // الصنف الأصلي). الترتيب لا الاسم، لأن صنفين قد يحملان نفس الاسم.
  final Map<int, int> _selected = {};

  /// True while the planned meal is being logged. A second tap is ignored.
  bool _logging = false;

  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1700))
    ..forward();

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  int _selectedIndex(int groupIndex, FoodCategoryGroup g) =>
      ((_selected[groupIndex] ?? 0).clamp(0, g.options.length - 1)).toInt();

  /// The meal's protein, carbs and fat: the planned meal's values plus the
  /// change of each alternative picked, as for the calories. Null when the
  /// meal is not from the plan, so no made-up numbers are shown.
  Macros? _totalMacros(List<FoodCategoryGroup> groups) {
    final base = widget.meal.source?.macros;
    if (base == null) return null;
    var protein = base.proteinG, carbs = base.carbsG, fat = base.fatG;
    for (var gi = 0; gi < groups.length; gi++) {
      final g = groups[gi];
      final original = g.options
          .firstWhere((o) => o.isOriginal, orElse: () => g.options.first)
          .planItem
          ?.macros;
      final picked = g.options[_selectedIndex(gi, g)].planItem?.macros;
      if (original == null || picked == null) continue;
      protein += picked.proteinG - original.proteinG;
      carbs += picked.carbsG - original.carbsG;
      fat += picked.fatG - original.fatG;
    }
    return Macros(proteinG: protein, carbsG: carbs, fatG: fat);
  }

  /// إجمالي السعرات = سعرات الوجبة الأصلية + فرق كل بديل مختار.
  int _totalCalories(List<FoodCategoryGroup> groups) {
    var total = widget.meal.calories;
    for (var gi = 0; gi < groups.length; gi++) {
      final g = groups[gi];
      final original = g.options
          .firstWhere((o) => o.isOriginal, orElse: () => g.options.first);
      total += g.options[_selectedIndex(gi, g)].calories - original.calories;
    }
    return total;
  }

  /// Marks the plan meal as eaten, with the food picked in each group (the
  /// planned item or an alternative). Once the log is kept on the device (the
  /// server copy goes through the offline queue) the screen closes and a short
  /// confirmation with an undo appears.
  Future<void> _logPlanned(Meal meal, List<FoodCategoryGroup> groups) async {
    if (_logging) return;
    HapticFeedback.mediumImpact();
    setState(() => _logging = true);
    final eaten = [
      for (var gi = 0; gi < groups.length; gi++)
        groups[gi].options[_selectedIndex(gi, groups[gi])].planItem,
    ].whereType<PlanItem>().toList();
    final result = await context
        .read<MealLogCubit>()
        .logPlanned(meal, eaten: eaten.isEmpty ? null : eaten);
    if (!mounted) return;
    setState(() => _logging = false);
    final entry = result.valueOrNull;
    if (entry == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(loadFailureMessage(context, result.failureOrNull)),
      ));
      return;
    }
    // A short confirmation with an undo, where the patient came from, in
    // place of a full success screen.
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<MealLogCubit>();
    final l10n = context.l10n;
    Navigator.of(context).pop();
    showMealLoggedSnack(
        messenger: messenger, cubit: cubit, l10n: l10n, entry: entry);
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    // The planned items and the alternatives the nutritionist allowed (5.1).
    final source = meal.source;
    final groups = source == null
        ? const <FoodCategoryGroup>[]
        : planSwapGroups(context, source);

    return BlocProvider<NutritionistCubit>(
      create: (context) =>
          NutritionistCubit(context.read<AppDependencies>().nutritionist)
            ..load(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppHeaderBar(title: meal.name),
        // The choice first; the totals and «سجّل» stay on screen below it.
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          children: [
            // Whose plan this is, until the home row names the nutritionist.
            const _PlanOwnerLine(),
            for (var gi = 0; gi < groups.length; gi++)
              _Reveal(
                anim: _intro,
                index: gi,
                child: _CategoryGroupCard(
                  group: groups[gi],
                  selectedIndex: _selectedIndex(gi, groups[gi]),
                  onSelect: (idx) {
                    if (idx == _selectedIndex(gi, groups[gi])) return;
                    HapticFeedback.selectionClick();
                    setState(() => _selected[gi] = idx);
                  },
                ),
              ),
          ],
        ),
        bottomNavigationBar: _TotalsBar(
          calories: _totalCalories(groups),
          macros: _totalMacros(groups),
          mealName: meal.name,
          busy: _logging,
          onLog: () => _logPlanned(meal, groups),
        ),
      ),
    );
  }
}

/// One caption line naming the nutritionist whose plan the meal is from.
/// Shows nothing until their name is known.
class _PlanOwnerLine extends StatelessWidget {
  const _PlanOwnerLine();

  @override
  Widget build(BuildContext context) {
    final nutritionist = context.watch<NutritionistCubit>().state.dataOrNull;
    final name = nutritionist?.name.trim() ?? '';
    if (name.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(Icons.verified_rounded,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              context.l10n.mealDetailApprovedBy(
                  nutritionist!.gender ?? 'unknown', name),
              style: AppTextStyles.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// الشريط السفلي: الإجمالي المباشر بعناوينه + زر التسجيل
// ═════════════════════════════════════════════════════════════════════════
/// The meal's live total (kcal, and each macro with its label next to the
/// number) and the log button, pinned under the choices.
class _TotalsBar extends StatelessWidget {
  const _TotalsBar({
    required this.calories,
    required this.macros,
    required this.mealName,
    required this.busy,
    required this.onLog,
  });

  final int calories;
  final Macros? macros;
  final String mealName;
  final bool busy;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String grams(double g) =>
        l10n.commonGramsShortValue(context.localizeDigits(g.round()));
    final m = macros;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(color: Color(0x140B2E30), blurRadius: 20),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(l10n.commonKcalValue(context.localizeDigits(calories)),
                      style: AppTextStyles.cardTitle
                          .copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 10),
                  if (m != null)
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.end,
                        children: [
                          _MacroPill(
                              '${l10n.macroProtein} ${grams(m.proteinG)}'),
                          _MacroPill('${l10n.macroCarbs} ${grams(m.carbsG)}'),
                          _MacroPill(
                              '${l10n.macroHealthyFats} ${grams(m.fatG)}'),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: MealDetailScreen.logButtonKey,
                onPressed: busy ? null : onLog,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button)),
                ),
                icon: const Icon(Icons.check_rounded, size: 20),
                label: Text(l10n.mealDetailLogMeal(mealName),
                    style: AppTextStyles.ctaText.copyWith(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A macro value with its label in one pill ("البروتين 50 غ"), never a bare
/// number in a box labelled elsewhere.
class _MacroPill extends StatelessWidget {
  const _MacroPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(text,
          style:
              AppTextStyles.pillLabel.copyWith(color: AppColors.textSecondary)),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// ظهور متتابع: يتلاشى العنصر ويصعد قليلاً حسب ترتيبه
// ═════════════════════════════════════════════════════════════════════════
class _Reveal extends StatelessWidget {
  final Animation<double> anim;
  final int index;
  final Widget child;
  const _Reveal({required this.anim, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.06).clamp(0.0, 0.6).toDouble();
    final a = CurvedAnimation(
        parent: anim,
        curve: Interval(start, start + 0.4, curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.07), end: Offset.zero)
            .animate(a),
        child: child,
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// مجموعة صنف (بروتين / نشويات / خضار)
// ═════════════════════════════════════════════════════════════════════════
class _CategoryGroupCard extends StatelessWidget {
  final FoodCategoryGroup group;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _CategoryGroupCard(
      {required this.group,
      required this.selectedIndex,
      required this.onSelect});

  static const Color _green = AppColors.success;

  @override
  Widget build(BuildContext context) {
    final bool locked = group.options.length == 1 && group.options.first.locked;
    final original = group.options
        .firstWhere((o) => o.isOriginal, orElse: () => group.options.first);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                    color: locked ? _green : AppColors.primary,
                    shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              if (locked)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.pill)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.l10n.mealDetailNoAlternative,
                          style: const TextStyle(
                              fontSize: 10.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w500)),
                      const SizedBox(width: 4),
                      const Icon(Icons.check_circle_outline_rounded,
                          size: 13, color: Colors.white),
                    ],
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(context.l10n.mealDetailChooseOne,
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < group.options.length; i++)
            _OptionTile(
              option: group.options[i],
              selected: locked || i == selectedIndex,
              calorieDelta: group.options[i].calories - original.calories,
              replacesName: original.name,
              originalMacros: original.planItem?.macros,
              onTap: locked ? null : () => onSelect(i),
            ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final FoodOption option;
  final bool selected;
  final int calorieDelta;
  final String replacesName;

  /// The planned food's macros, to say how this alternative differs.
  final Macros? originalMacros;
  final VoidCallback? onTap;

  const _OptionTile({
    required this.option,
    required this.selected,
    required this.calorieDelta,
    required this.replacesName,
    this.originalMacros,
    this.onTap,
  });

  /// "البروتين أقل بـ 7 غ": each macro that differs by a gram or more, in
  /// words, so two alternatives with the same calories don't look the same.
  List<String> _differences(BuildContext context) {
    final base = originalMacros, own = option.planItem?.macros;
    if (base == null || own == null) return const [];
    final l10n = context.l10n;
    return [
      for (final (label, diff) in [
        (l10n.macroProtein, own.proteinG - base.proteinG),
        (l10n.macroCarbs, own.carbsG - base.carbsG),
        (l10n.macroHealthyFats, own.fatG - base.fatG),
      ])
        if (diff.round() != 0)
          diff > 0
              ? l10n.mealDetailMoreOf(
                  label, context.localizeDigits(diff.round()))
              : l10n.mealDetailLessOf(
                  label, context.localizeDigits(-diff.round())),
    ];
  }

  static String _short(String name) => name.split(' ').take(2).join(' ');

  @override
  Widget build(BuildContext context) {
    final bool original = option.isOriginal;
    final bool locked = option.locked;
    final bool hasDesc = locked && option.macroLabel.trim().isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? AppColors.panel : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.hairline,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.05 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: _FoodThumb(option: option),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(option.name,
                          style: AppTextStyles.body.copyWith(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      if (original && !locked)
                        _pill(context.l10n.mealDetailOriginalItem, filled: true)
                      else if (!original && !locked)
                        _pill(
                            context.l10n
                                .mealDetailReplaces(_short(replacesName)),
                            filled: false),
                      ...foodTagBadges(context.l10n, option.planItem),
                    ],
                  ),
                  if (!original && !locked)
                    for (final d in _differences(context))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(d,
                            style: AppTextStyles.caption.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600)),
                      ),
                  if (hasDesc) ...[
                    const SizedBox(height: 4),
                    Text(option.macroLabel,
                        style: AppTextStyles.caption.copyWith(fontSize: 11)),
                  ],
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                      children: [
                        TextSpan(
                          text: context.l10n.commonGramsValue(option.grams),
                          style: const TextStyle(
                              color: AppColors.primaryInk,
                              fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: '  •  '),
                        TextSpan(
                            text: context.l10n
                                .commonCaloriesValue(option.calories)),
                        // A signed number is isolated left-to-right, so the
                        // sign stays in front of it in Arabic too.
                        if (!original && !locked && calorieDelta != 0)
                          TextSpan(
                              text: ' \u2066(${calorieDelta > 0 ? '+' : '−'}'
                                  '${calorieDelta.abs()})\u2069'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            _RadioMark(selected: selected, locked: locked),
          ],
        ),
      ),
    );
  }

  static Widget _pill(String text, {required bool filled}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : null,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: filled ? null : Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: filled ? Colors.white : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// صورة الصنف. استبدلي الأيقونة بـ Image.asset / Image.network عندما تتوفر
/// صورة في موديل FoodOption.
class _FoodThumb extends StatelessWidget {
  final FoodOption option;
  const _FoodThumb({required this.option});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.warningCardBg, AppColors.warningCardBorder],
        ),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Icon(categoryIcon(option), size: 28, color: AppColors.warning),
    );
  }
}

/// دائرة الاختيار: قفزة مرنة للعلامة + موجة تتسع عند الاختيار، وقفل يهتزّ.
class _RadioMark extends StatefulWidget {
  final bool selected;
  final bool locked;
  const _RadioMark({required this.selected, required this.locked});

  @override
  State<_RadioMark> createState() => _RadioMarkState();
}

class _RadioMarkState extends State<_RadioMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void didUpdateWidget(covariant _RadioMark old) {
    super.didUpdateWidget(old);
    if (!old.selected && widget.selected) _ripple.forward(from: 0);
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.selected || widget.locked;
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _ripple,
            builder: (_, __) {
              final t = Curves.easeOutCubic.transform(_ripple.value);
              if (_ripple.value == 0 || _ripple.value == 1) {
                return const SizedBox.shrink();
              }
              return Container(
                width: 28 + 16 * t,
                height: 28 + 16 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: (1 - t) * 0.5),
                      width: 2),
                ),
              );
            },
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? AppColors.primary : AppColors.panel,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              switchInCurve: Curves.elasticOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: widget.locked
                  ? const _ShakingLock(key: ValueKey('lock'))
                  : (widget.selected
                      ? const Icon(Icons.check_rounded,
                          key: ValueKey('check'), size: 17, color: Colors.white)
                      : const SizedBox.shrink(key: ValueKey('empty'))),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShakingLock extends StatelessWidget {
  const _ShakingLock({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOut,
      builder: (_, v, child) => Transform.rotate(
        angle: math.sin(v * math.pi * 5) * (1 - v) * 0.4,
        child: child,
      ),
      child: const Icon(Icons.lock_rounded, size: 14, color: Colors.white),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// عناصر عامة محفوظة كما كانت (قد تُستخدم في شاشات أخرى)
// ═════════════════════════════════════════════════════════════════════════

/// One macronutrient: tinted glyph above the value and the label.
class MacroTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color tintBg;

  const MacroTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    required this.tintBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
          color: tintBg.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppRadius.cardSmall)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: tint),
          const SizedBox(height: 6),
          FittedBox(
            child: Text(value,
                style:
                    AppTextStyles.body.copyWith(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          FittedBox(
            child: Text(label,
                maxLines: 1,
                style: AppTextStyles.caption.copyWith(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

/// Per-option food glyph — derived from the option's macro label (and, as a
/// fallback, the food name).
IconData categoryIcon(FoodOption option) {
  // A food from the plan carries its macro code, whatever the language.
  switch (option.macro) {
    case 'protein':
      return Icons.set_meal_outlined;
    case 'carbs':
      return Icons.bakery_dining_outlined;
    case 'fat':
      return Icons.water_drop_outlined;
  }
  final label = '${option.macroLabel} ${option.name}';
  if (label.contains('بروتين')) return Icons.set_meal_outlined;
  if (label.contains('كارب') || label.contains('نشويات')) {
    return Icons.bakery_dining_outlined;
  }
  if (label.contains('دهون')) return Icons.water_drop_outlined;
  if (label.contains('فاكهة')) return Icons.apple_rounded;
  if (label.contains('خضار') || label.contains('ألياف')) {
    return Icons.eco_outlined;
  }
  return Icons.restaurant_menu_rounded;
}
