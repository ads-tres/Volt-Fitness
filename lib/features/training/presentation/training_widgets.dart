import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../data/training_repository.dart';
import '../domain/training.dart';
import 'ask_session_sheet.dart';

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
String sessionWhen(AppLocalizations l10n, DateText dates, TrainingSession session) =>
    l10n.sessionWhen(dates.weekdayDate(session.startsAt.date), dates.time(session.startsAt.wallClock), session.minutes);

/// The Plan tab's personal training: the member's training, current first,
/// and the way to buy some. Nothing while it loads, and nothing at all at a
/// gym that sells none and where the member has none.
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
        if (ordered.isNotEmpty) ...[const SizedBox(height: 22), SectionHeader(l10n.trainingTitle, space: 0)],
        for (final training in ordered) TrainingCard(training: training),
        if (sells)
          OpenRow(
            title: trainings.isEmpty ? l10n.trainingTitle : l10n.trainingBuy,
            subtitle: trainings.isEmpty ? l10n.trainingNoneBody : null,
            onTap: () => context.go(AppRoutes.buyTraining),
          ),
      ],
    );
  }
}

/// A training at a glance: sessions left to book as a dial, the package, the
/// trainer and what is owed, with the way to ask for a session.
class TrainingCard extends ConsumerWidget {
  const TrainingCard({super.key, required this.training});

  final Training training;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final left = training.isCurrent ? training.leftToBook : 0;
    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 16),
      onTap: () => context.go(AppRoutes.training(training.id)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Dial(
                size: 60,
                total: training.sessionsCount,
                left: left,
                child: ExcludeSemantics(child: DialNumber('$left', size: 20)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(training.packageName, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    if (training.trainerName.isNotEmpty)
                      Text(l10n.trainingWith(training.trainerName), style: textTheme.bodySmall),
                    if (training.isCurrent)
                      Text(
                        l10n.trainingLeftToBook(training.leftToBook, training.sessionsCount),
                        style: textTheme.bodySmall,
                      )
                    else
                      Text(
                        '${trainingStatusLabel(l10n, training.status)} · '
                        '${l10n.planDates(dates.date(training.startsOn), dates.date(training.endsOn))}',
                        style: textTheme.bodySmall,
                      ),
                    if (training.owes)
                      StatusText.attention(
                        l10n.trainingOwes(training.balanceDue!.format(ref.watch(languageCodeProvider))),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Chevron(),
            ],
          ),
          if (training.canAsk) ...[
            const SizedBox(height: 14),
            PrimaryButton(
              label: l10n.trainingAsk,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: () => unawaited(showAskSessionSheet(context, training)),
            ),
          ],
        ],
      ),
    );
  }
}
