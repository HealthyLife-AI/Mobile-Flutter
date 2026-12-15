import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../domain/entities/meal_entities.dart';
import '../../domain/entities/meal_plan_entities.dart';
import '../../l10n/l10n.dart';
import '../bloc/meal_log/meal_log_cubit.dart';
import '../bloc/meal_plan/meal_plan_cubit.dart';
import 'load_error_view.dart';

/// How long the patient can undo a meal they just logged.
const Duration mealUndoWindow = Duration(seconds: 6);

/// Logs [meal] as planned and shows the confirmation with its undo, or the
/// reason it could not be logged. Takes what outlives the screen that asked,
/// so a bottom sheet can close first.
Future<void> logPlannedAndConfirm({
  required ScaffoldMessengerState messenger,
  required MealLogCubit cubit,
  required AppLocalizations l10n,
  required Meal meal,

  /// The foods eaten, an alternative in place of a planned food where one was
  /// picked. Null: the meal as planned.
  List<PlanItem>? eaten,
}) async {
  final result = await cubit.logPlanned(meal, eaten: eaten);
  final entry = result.valueOrNull;
  if (entry == null) {
    messenger.showSnackBar(
        SnackBar(content: Text(loadFailureText(l10n, result.failureOrNull))));
    return;
  }
  showMealLoggedSnack(
      messenger: messenger, cubit: cubit, l10n: l10n, entry: entry);
}

/// The confirmation after a meal or a food is logged: a compact card over the
/// screen the patient came from, with what was logged, the day's calories
/// against the target, «تراجع» and «تم».
///
/// It replaces both the snack bar and the full success screen: the patient
/// stays where they were and the next meal is one tap away. Undo removes the
/// log (a log still waiting in the offline queue is dropped before it is
/// sent); after the window the log can still be edited or deleted from
/// today's record.
///
/// Takes the messenger and cubit, not a context, so it can be called right
/// after the screen that logged the meal has been closed.
void showMealLoggedSnack({
  required ScaffoldMessengerState messenger,
  required MealLogCubit cubit,
  required AppLocalizations l10n,
  required MealLogEntry entry,
}) {
  Future<void> undo() async {
    messenger.hideCurrentSnackBar();
    final result = await cubit.delete(entry.id);
    if (result.isSuccess) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.mealUndoFailed)));
  }

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: mealUndoWindow,
      // The undo is only for the next few seconds, even though the card has
      // buttons of its own.
      persist: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      content: MealLoggedCard(
        entry: entry,
        cubit: cubit,
        onUndo: undo,
        onDone: messenger.hideCurrentSnackBar,
      ),
    ));
}

/// The card [showMealLoggedSnack] shows.
class MealLoggedCard extends StatelessWidget {
  const MealLoggedCard({
    super.key,
    required this.entry,
    required this.cubit,
    required this.onUndo,
    required this.onDone,
  });

  final MealLogEntry entry;
  final MealLogCubit cubit;
  final VoidCallback onUndo;
  final VoidCallback onDone;

  /// Today's calorie target from the plan; 0 when there is no plan to read.
  static int _target(BuildContext context) {
    try {
      return context
              .read<MealPlanCubit>()
              .state
              .dataOrNull
              ?.totalOn(clock.now())
              .calories
              .round() ??
          0;
    } on ProviderNotFoundException {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final target = _target(context);
    final eaten = cubit.state.totalCalories;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
        boxShadow: [
          BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(l10n.mealLoggedSnack(entry.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
          if (target > 0) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 32, end: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      l10n.homeKcalOfTarget(context.localizeDigits(eaten),
                          context.localizeDigits(target)),
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (eaten / target).clamp(0.0, 1.0),
                      minHeight: 6,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryTint,
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: onUndo, child: Text(l10n.mealUndo)),
              TextButton(onPressed: onDone, child: Text(l10n.mealLoggedDone)),
            ],
          ),
        ],
      ),
    );
  }
}
