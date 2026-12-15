import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_text_styles.dart';
import '../../domain/entities/meal_entities.dart';
import '../../l10n/l10n.dart';

/// The actions a planned meal has, the same on home and in today's plan
/// (docs/ux/core-flow-redesign.md §3): «سجّل» logs it as planned in one tap,
/// and «بدّل» opens it to pick alternatives — only when it has any. On the
/// next meal «سجّل» is the screen's filled primary action; elsewhere it is
/// tonal.
class MealLogActions extends StatelessWidget {
  const MealLogActions({
    super.key,
    required this.meal,
    required this.onLog,
    required this.onSwap,
    this.primary = false,
    this.busy = false,
  });

  final Meal meal;
  final VoidCallback onLog;
  final VoidCallback onSwap;

  /// The next meal: «سجّل» is filled.
  final bool primary;

  /// A log is on its way: «سجّل» waits, so a second tap does nothing.
  final bool busy;

  /// Whether any food of the meal has an alternative in the plan.
  static bool hasAlternatives(Meal meal) =>
      meal.source?.items.any((i) => i.alternatives.isNotEmpty) ?? false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button));
    final logColor = primary ? Colors.white : AppColors.primaryInk;
    return Row(children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: busy ? null : onLog,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor:
                primary ? AppColors.primary : AppColors.primaryTint,
            foregroundColor: logColor,
            shape: shape,
          ),
          icon: const Icon(Icons.check_rounded, size: 20),
          label: Text(l10n.mealAte,
              semanticsLabel: l10n.mealLogSemantics(meal.name),
              style: AppTextStyles.ctaText
                  .copyWith(fontSize: 15, color: logColor)),
        ),
      ),
      if (hasAlternatives(meal)) ...[
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: onSwap,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            backgroundColor: AppColors.primaryTint,
            foregroundColor: AppColors.primaryInk,
            shape: shape,
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          icon: const Icon(Icons.swap_horiz_rounded, size: 20),
          label: Text(l10n.mealDetailsAndSwaps,
              semanticsLabel: l10n.mealSwapSemantics(meal.name),
              style: AppTextStyles.ctaText
                  .copyWith(fontSize: 15, color: AppColors.primaryInk)),
        ),
      ],
    ]);
  }
}
