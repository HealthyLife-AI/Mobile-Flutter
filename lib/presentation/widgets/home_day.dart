import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_text_styles.dart';
import '../../domain/entities/meal_entities.dart';
import '../../domain/entities/meal_plan_entities.dart';
import '../../l10n/l10n.dart';
import '../bloc/patient_features_cubits.dart';

/// Home, at the top: the day at a glance, in one compact light card
/// (docs/ux/core-flow-redesign.md §4).
///
/// The calories logged out of the plan's target with a bar, the meals logged
/// out of the day's in words, and one sentence: the nutritionist's line for
/// today when there is one (from `GET /me/today`), else what the next meal is.
/// The day's activities from the same answer sit under it.
class HomeDayCard extends StatelessWidget {
  const HomeDayCard({
    super.key,
    required this.logged,
    required this.total,
    required this.eatenKcal,
    required this.targetKcal,
    required this.nextMeal,
  });

  final int logged;
  final int total;
  final int eatenKcal;
  final int targetKcal;

  /// The first meal not logged yet, or null when the day is done.
  final Meal? nextMeal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = context.watch<TodayCubit>().state.dataOrNull;
    final sentence = today?.motivation ??
        (nextMeal == null
            ? l10n.logMealAllLogged
            : l10n.homeNextMealIs(nextMeal!.name));
    final activities = today?.activities ?? const [];
    final progress =
        targetKcal == 0 ? 0.0 : (eatenKcal / targetKcal).clamp(0.0, 1.0);

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    l10n.homeKcalOfTarget(context.localizeDigits(eatenKcal),
                        context.localizeDigits(targetKcal)),
                    style: AppTextStyles.sectionHeading
                        .copyWith(color: AppColors.primaryInk),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                    l10n.homeMealsLogged(context.localizeDigits(logged),
                        context.localizeDigits(total)),
                    style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryTint,
              ),
            ),
            const SizedBox(height: 10),
            Text(sentence,
                style: AppTextStyles.secondary.copyWith(height: 1.5)),
            for (final activity in activities) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.directions_walk_rounded,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      [
                        activity.title,
                        if (activity.durationMinutes case final m?)
                          l10n.durationMinutes(m, context.localizeDigits(m)),
                        if (activity.timesPerDay case final t?)
                          l10n.timesPerDay(t, context.localizeDigits(t)),
                      ].join(' • '),
                      style: AppTextStyles.secondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

IconData mealTypeIcon(PlanMealType? type) => switch (type) {
      PlanMealType.breakfast => Icons.free_breakfast_outlined,
      PlanMealType.lunch => Icons.restaurant_rounded,
      PlanMealType.dinner => Icons.dinner_dining_rounded,
      PlanMealType.snack => Icons.eco_rounded,
      _ => Icons.restaurant_menu_rounded,
    };

/// One of today's meals on home. The next meal is highlighted with its two
/// actions; the others are one compact row.
class HomeMealTile extends StatelessWidget {
  const HomeMealTile({
    super.key,
    required this.meal,
    required this.isNext,
    required this.onOpen,
    this.actions,
  });

  final Meal meal;
  final bool isNext;

  /// Opens the meal's details (amounts, alternatives, the full log path).
  final VoidCallback onOpen;

  /// «سجّل» / «بدّل» ([MealLogActions]) under a meal not logged yet.
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final logged = meal.status == MealStatus.logged;
    final summary = [
      if (isNext) l10n.commonKcalValue(context.localizeDigits(meal.calories)),
      ...meal.items.map((i) => i.name),
    ].join(' · ');

    final head = Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.cardSmall),
          ),
          child: Icon(mealTypeIcon(meal.source?.type),
              color: AppColors.primaryInk, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(meal.name, style: AppTextStyles.cardTitle),
                  if (isNext) _Chip(text: l10n.homeNextMealChip),
                ],
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (logged)
          _Chip(text: l10n.homeLogged, icon: Icons.check_circle_rounded),
      ],
    );

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
            color: isNext ? AppColors.primary : AppColors.border,
            width: isNext ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head,
              if (actions != null) ...[const SizedBox(height: 12), actions!],
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.primaryInk),
            const SizedBox(width: 4),
          ],
          Text(text, style: AppTextStyles.pillLabel),
        ],
      ),
    );
  }
}

/// "Ate something off plan? Log it" — opens the log sheet.
class HomeOffPlanCard extends StatelessWidget {
  const HomeOffPlanCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                ),
                child: const Icon(Icons.search_rounded,
                    color: AppColors.primaryInk, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(l10n.homeOffPlanQuestion,
                      style: AppTextStyles.cardTitle)),
              const SizedBox(width: 8),
              Text(l10n.homeOffPlanAction,
                  style: AppTextStyles.pillLabel
                      .copyWith(color: AppColors.primaryInk)),
              const Icon(Icons.chevron_left_rounded,
                  color: AppColors.primaryInk),
            ],
          ),
        ),
      ),
    );
  }
}
