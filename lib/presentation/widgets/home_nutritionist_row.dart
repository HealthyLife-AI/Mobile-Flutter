import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/app_dependencies.dart';
import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_text_styles.dart';
import '../../l10n/l10n.dart';
import '../bloc/appointments/appointments_cubit.dart';
import '../bloc/nutritionist/nutritionist_cubit.dart';
import '../bloc/reviews/reviews_cubit.dart';
import '../date_labels.dart';
import '../screens/reviews_screen.dart';

/// Home, under the next meal: the nutritionist who follows the patient, in
/// one compact card (docs/ux/core-flow-redesign.md §4.2). Their name, their
/// latest note on one line, and the next appointment; each line only when
/// its data exists, and no card at all when none does. A tap opens the
/// notes. Progress keeps its own entry to the notes.
class HomeNutritionistRow extends StatelessWidget {
  const HomeNutritionistRow({super.key});

  /// The card, when it is shown.
  static const cardKey = ValueKey('home-nutritionist-row');

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
            create: (_) => NutritionistCubit(deps.nutritionist)..load()),
        BlocProvider(create: (_) => ReviewsCubit(deps.reviews)..load()),
        BlocProvider(
            create: (_) => AppointmentsCubit(deps.appointments)..load()),
      ],
      child: const _Card(),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nutritionist = context.watch<NutritionistCubit>().state.dataOrNull;
    final reviews = context.watch<ReviewsCubit>().state.dataOrNull ?? const [];
    final appointments =
        context.watch<AppointmentsCubit>().state.dataOrNull ?? const [];

    final name = nutritionist?.name.trim() ?? '';
    final latest = reviews.isEmpty
        ? null
        : (reviews.toList()
              ..sort((a, b) => (b.createdAt ?? DateTime(0))
                  .compareTo(a.createdAt ?? DateTime(0))))
            .first;
    final note = latest?.note.trim() ?? '';
    final now = clock.now();
    final upcoming = appointments.where((a) => a.startsAt.isAfter(now)).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final next = upcoming.firstOrNull;

    if (name.isEmpty && note.isEmpty && next == null) {
      return const SizedBox.shrink();
    }
    return Material(
      key: HomeNutritionistRow.cardKey,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.hairline)),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card)),
        onTap: () => Navigator.of(context)
            .push(AppPageRoute(builder: (_) => const ReviewsScreen())),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name.isNotEmpty)
                _Line(
                  icon: Icons.person_outline_rounded,
                  // The name alone: with the role after it, it no longer
                  // fits one line on a phone.
                  text: name,
                  style: AppTextStyles.cardTitle,
                  trailing: true,
                ),
              if (note.isNotEmpty)
                _Line(
                    icon: Icons.chat_bubble_outline_rounded,
                    text: note,
                    style: AppTextStyles.secondary),
              if (next != null)
                _Line(
                  icon: Icons.event_rounded,
                  text: l10n.progressNextAppointment(
                      dayAndTimeLabel(context, next.startsAt)),
                  style: AppTextStyles.secondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of the card: an icon and one line of text.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.text,
    required this.style,
    this.trailing = false,
  });

  final IconData icon;
  final String text;
  final TextStyle style;

  /// Shows the chevron that says the card opens something.
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
        if (trailing)
          // Points forward: Material mirrors the chevron in Arabic.
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textSecondary),
      ]),
    );
  }
}
