import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_text_styles.dart';
import '../../domain/entities/meal_entities.dart';
import '../../l10n/l10n.dart';
import '../bloc/meal_log/meal_log_cubit.dart';
import '../widgets/app_header_bar.dart';
import '../widgets/gradient_cta_button.dart';
import '../widgets/load_error_view.dart';
import '../widgets/meal_logged_snack.dart';

/// Servings, in half-serving steps, for a recipe without a cooked weight.
/// Replaces the grams screen for such a recipe: the patient never sees grams.
/// The log is stored as grams of the recipe's own basis (`servings` x
/// `serving_g`), so every other screen reads it as any other log.
class ServingsSelectorScreen extends StatefulWidget {
  final SearchableFood food;
  const ServingsSelectorScreen({super.key, required this.food});

  /// The grams a number of servings is logged as.
  static int gramsFor(double servings, double servingGrams) =>
      (servings * servingGrams).round().clamp(1, 5000);

  @override
  State<ServingsSelectorScreen> createState() => _ServingsSelectorScreenState();
}

class _ServingsSelectorScreenState extends State<ServingsSelectorScreen> {
  double _servings = 1;
  bool _saving = false;

  int get _grams => ServingsSelectorScreen.gramsFor(
      _servings, widget.food.servingGrams ?? 100);

  int get _calories => (_grams * widget.food.caloriesPer100g / 100).round();

  void _change(double delta) {
    final next = (_servings + delta).clamp(0.5, 20.0);
    if (next == _servings) return;
    HapticFeedback.selectionClick();
    setState(() => _servings = next);
  }

  String _label() {
    final text = _servings == _servings.roundToDouble()
        ? _servings.round().toString()
        : _servings.toStringAsFixed(1);
    return context.l10n.servingsCount(context.localizeDigits(text));
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final result =
        await context.read<MealLogCubit>().logFood(widget.food, grams: _grams);
    if (!mounted) return;
    setState(() => _saving = false);
    final entry = result.valueOrNull;
    if (entry == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(loadFailureMessage(context, result.failureOrNull)),
      ));
      return;
    }
    showMealLoggedSnack(
        messenger: ScaffoldMessenger.of(context),
        cubit: context.read<MealLogCubit>(),
        l10n: context.l10n,
        entry: entry);
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(title: l10n.servingsTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              children: [
                Text(widget.food.name,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cardTitle),
                const SizedBox(height: 4),
                Text(l10n.servingsHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      tooltip: '−',
                      onPressed: _servings > 0.5 ? () => _change(-0.5) : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(_label(), style: AppTextStyles.cardTitle),
                    ),
                    IconButton.filledTonal(
                      tooltip: '+',
                      onPressed: _servings < 20 ? () => _change(0.5) : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: GradientCtaButton(
            label: l10n.quantityLogKcal(context.localizeDigits(_calories)),
            icon: Icons.check_circle_outline_rounded,
            loading: _saving,
            onPressed: _saving ? null : _confirm,
          ),
        ),
      ),
    );
  }
}
