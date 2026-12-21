import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../data/training_repository.dart';
import '../domain/training.dart';

String trainingStatusLabel(AppLocalizations l10n, TrainingStatus status) => switch (status) {
  TrainingStatus.upcoming => l10n.trainingStatusUpcoming,
  TrainingStatus.active => l10n.trainingStatusActive,
  TrainingStatus.usedUp => l10n.trainingStatusUsedUp,
  TrainingStatus.expired => l10n.trainingStatusExpired,
  TrainingStatus.cancelled => l10n.statusCancelled,
  TrainingStatus.unknown => l10n.statusUnknown,
};

String sessionStatusLabel(AppLocalizations l10n, TrainingSessionStatus status) => switch (status) {
  TrainingSessionStatus.requested => l10n.sessionRequested,
  TrainingSessionStatus.booked => l10n.sessionBooked,
  TrainingSessionStatus.done => l10n.sessionDone,
  TrainingSessionStatus.noShow => l10n.sessionNoShow,
  TrainingSessionStatus.cancelled => l10n.statusCancelled,
  TrainingSessionStatus.declined => l10n.sessionDeclined,
  TrainingSessionStatus.unknown => l10n.statusUnknown,
};

/// "Tue, Dec 3 · 6:00 PM · 60 min", at the gym's time.
String sessionWhen(AppLocalizations l10n, DateText dates, TrainingSession session) => l10n.sessionWhen(
  dates.weekdayDate(session.startsAt.date),
  dates.time(session.startsAt.wallClock),
  session.minutes,
);

/// The Membership tab's personal training: the member's training, current
/// first, and the way to buy some. Nothing while it loads, and nothing at
/// all at a gym that sells none and where the member has none.
class TrainingSection extends ConsumerWidget {
  const TrainingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final trainings = ref.watch(trainingsProvider).value ?? const <Training>[];
    final sells = ref.watch(trainingShopProvider).value?.packages.isNotEmpty ?? false;
    if (trainings.isEmpty && !sells) return const SizedBox.shrink();
    final ordered = [...trainings.where((training) => training.isCurrent), ...trainings.where((t) => !t.isCurrent)];

    return Column(
      key: const Key('training'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        SectionHeader(l10n.trainingTitle),
        for (final training in ordered)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: TrainingCard(training: training)),
        if (sells)
          AppCard(
            padding: const EdgeInsets.all(14),
            onTap: () => context.go(AppRoutes.buyTraining),
            child: Row(
              children: [
                _Badge(icon: Icons.add_rounded, color: context.brand.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.trainingBuy, style: Theme.of(context).textTheme.titleSmall),
                      if (trainings.isEmpty) Text(l10n.trainingNoneBody, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, color: context.brand.primary),
              ],
            ),
          ),
      ],
    );
  }
}

/// A training at a glance: package, trainer, sessions left and what is owed.
class TrainingCard extends ConsumerWidget {
  const TrainingCard({super.key, required this.training});

  final Training training;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go(AppRoutes.training(training.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Badge(
            icon: Icons.fitness_center_rounded,
            color: training.isCurrent ? context.brand.primary : AppColors.textTertiary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(training.packageName, style: textTheme.titleSmall)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        trainingStatusLabel(l10n, training.status),
                        textAlign: TextAlign.end,
                        style: textTheme.labelLarge?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                Text(
                  [
                    if (training.trainerName.isNotEmpty) l10n.trainingWith(training.trainerName),
                    l10n.planDates(dates.date(training.startsOn), dates.date(training.endsOn)),
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
                if (training.isCurrent) ...[
                  const SizedBox(height: 6),
                  Text(l10n.trainingLeftToBook(training.leftToBook, training.sessionsCount), style: textTheme.bodyMedium),
                ],
                if (training.owes)
                  Text(
                    l10n.trainingOwes(training.balanceDue!.format(languageCode)),
                    style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadii.tile)),
    child: Icon(icon, color: color, size: 22),
  );
}
