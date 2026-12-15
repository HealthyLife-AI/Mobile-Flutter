import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../domain/entities/meal_entities.dart';
import '../../domain/entities/meal_plan_entities.dart';
import '../../l10n/l10n.dart';
import '../bloc/meal_log/meal_log_cubit.dart';
import '../bloc/meal_plan/meal_plan_cubit.dart';
import '../meal_plan_view.dart';
import '../screens/food_search_screen.dart';
import '../screens/meal_detail_screen.dart';
import 'meal_logged_snack.dart';
import 'meal_log_actions.dart';

/// «ماذا أكلت؟»: a bottom sheet over the screen the patient is on, opened by
/// the + of the bottom bar (and the daily log, a push, a notification).
/// Today's meals carry the same actions as on Home: «سجّل» logs one in a tap,
/// «بدّل» opens the meal sheet to pick alternatives. One row leads to the
/// food search for something that is not in the plan.
Future<void> showLogMealSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const LogMealSheet(),
    );

class LogMealSheet extends StatefulWidget {
  const LogMealSheet({super.key});

  @override
  State<LogMealSheet> createState() => _LogMealSheetState();
}

class _LogMealSheetState extends State<LogMealSheet> {
  /// Closes the sheet, then runs [then] with the pieces that outlive it.
  void _closeThen(void Function(NavigatorState navigator) then) {
    final navigator = Navigator.of(context);
    navigator.pop();
    then(navigator);
  }

  void _eat(Meal meal) {
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<MealLogCubit>();
    final l10n = context.l10n;
    _closeThen((_) => logPlannedAndConfirm(
        messenger: messenger, cubit: cubit, l10n: l10n, meal: meal));
  }

  void _openDetails(Meal meal) => _closeThen((navigator) => navigator
      .push(AppPageRoute(builder: (_) => MealDetailScreen(meal: meal))));

  void _openSearch() => _closeThen((navigator) =>
      navigator.push(AppPageRoute(builder: (_) => const FoodSearchScreen())));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(l10n.logMealTitle, style: AppTextStyles.h1)),
              IconButton(
                tooltip: l10n.commonClose,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: AppColors.background),
              ),
            ]),
            const SizedBox(height: 12),
            _PlanMeals(onEat: _eat, onSwap: _openDetails),
            const SizedBox(height: 4),
            _OffPlanRow(onTap: _openSearch),
          ],
        ),
      ),
    );
  }
}

class _PlanMeals extends StatelessWidget {
  const _PlanMeals({required this.onEat, required this.onSwap});

  /// «سجّل»: the meal as planned, in one tap.
  final ValueChanged<Meal> onEat;

  /// «بدّل»: the meal sheet, to pick alternatives.
  final ValueChanged<Meal> onSwap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = context.watch<MealPlanCubit>().state.dataOrNull;
    final log = context.watch<MealLogCubit>().state;
    final meals = plan == null
        ? const <Meal>[]
        : planMealsFor(context, plan, clock.now(),
            isLogged: log.isPlannedLogged);

    if (meals.isEmpty) {
      return _Note(
        icon: Icons.event_busy_outlined,
        text: plan == null ? l10n.planEmptyTitle : l10n.planNoMealToday,
      );
    }
    final next = meals.where((m) => m.status != MealStatus.logged).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (next == null) ...[
          _Note(icon: Icons.check_circle_outline, text: l10n.logMealAllLogged),
          const SizedBox(height: 12),
        ],
        for (final meal in meals)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _MealRow(
              meal: meal,
              actions: meal.status == MealStatus.logged
                  ? null
                  : MealLogActions(
                      meal: meal,
                      primary: identical(meal, next),
                      onLog: () => onEat(meal),
                      onSwap: () => onSwap(meal),
                    ),
            ),
          ),
      ],
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({required this.meal, required this.actions});

  final Meal meal;

  /// «سجّل» and «بدّل»; null for a logged meal.
  final Widget? actions;

  static IconData _icon(PlanMealType? type) => switch (type) {
        PlanMealType.breakfast => Icons.free_breakfast_outlined,
        PlanMealType.lunch => Icons.restaurant_rounded,
        PlanMealType.dinner => Icons.dinner_dining_rounded,
        PlanMealType.snack => Icons.eco_rounded,
        _ => Icons.restaurant_menu_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final logged = meal.status == MealStatus.logged;
    final summary = meal.items.map((i) => i.name).take(3).join(' · ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.background, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: logged ? AppColors.successBg : AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(_icon(meal.source?.type),
                  color: logged ? AppColors.success : AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.name, style: AppTextStyles.cardTitle),
                  Text(
                    summary.isEmpty
                        ? l10n.commonCaloriesValue(meal.calories)
                        : '${l10n.commonCaloriesValue(meal.calories)} · $summary',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            if (logged) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle_rounded,
                  size: 18, color: AppColors.success),
              const SizedBox(width: 4),
              Text(l10n.homeLogged,
                  style: AppTextStyles.caption.copyWith(
                      color: AppColors.success, fontWeight: FontWeight.w700)),
            ],
          ]),
          if (actions case final actions?) ...[
            const SizedBox(height: 10),
            actions,
          ],
        ],
      ),
    );
  }
}

/// «شيء آخر خارج الخطة»: the quiet way to the food search.
class _OffPlanRow extends StatelessWidget {
  const _OffPlanRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              const Icon(Icons.search_rounded, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(context.l10n.logSheetSomethingElse,
                    style: AppTextStyles.body.copyWith(
                        color: AppColors.primaryInk,
                        fontWeight: FontWeight.w700)),
              ),
              // Points forward: Material mirrors the chevron in Arabic.
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: AppTextStyles.secondary)),
      ]),
    );
  }
}
