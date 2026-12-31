import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/membership.dart';

/// What the dial and the line beside it say about a membership today.
final class PlanStanding {
  const PlanStanding({
    required this.word,
    required this.status,
    this.number,
    this.under,
    this.statusColor = AppColors.textSecondary,
    this.total = Dial.most,
    this.left = 0,
    this.paused = false,
  });

  factory PlanStanding.of(AppLocalizations l10n, DateText dates, LocalDate today, Membership membership) {
    final left = membership.daysLeft(today);
    final total = membership.totalDays;
    return switch (membership.status) {
      MembershipStatus.expired => PlanStanding(
        number: '0',
        word: l10n.daysLeftWord(0),
        under: l10n.gaugeEnded(dates.dayMonth(membership.endsOn)),
        status: l10n.statusExpired,
        statusColor: AppColors.attention,
        total: total,
      ),
      MembershipStatus.frozen => PlanStanding(
        number: '$left',
        word: l10n.daysLeftPausedWord(left),
        under: switch (membership.frozenUntil) {
          final until? => l10n.backOnDay(dates.dayMonth(until.addDays(1))),
          null => null,
        },
        status: l10n.statusFrozen,
        total: total,
        left: left,
        paused: true,
      ),
      MembershipStatus.pending => PlanStanding(
        number: '${today.daysUntil(membership.startsOn)}',
        word: l10n.daysToGoWord(today.daysUntil(membership.startsOn)),
        under: l10n.gaugeStarts(dates.dayMonth(membership.startsOn)),
        status: l10n.statusPending,
        left: Dial.most,
        paused: true,
      ),
      MembershipStatus.cancelled => PlanStanding(word: l10n.gaugeCancelled, status: l10n.statusCancelled),
      MembershipStatus.active || MembershipStatus.unknown => PlanStanding(
        number: left == 0 ? null : '$left',
        word: left == 0 ? l10n.gaugeLastDay : l10n.daysLeftWord(left),
        under: left == 0 ? l10n.gaugeEndsToday : l10n.gaugeEnds(dates.dayMonth(membership.endsOn)),
        status: membership.status == MembershipStatus.unknown
            ? l10n.statusUnknown
            : membership.endsSoon(today)
            ? l10n.statusEndsSoon
            : l10n.statusActive,
        statusColor: membership.status == MembershipStatus.unknown
            ? AppColors.textSecondary
            : membership.endsSoon(today)
            ? AppColors.attention
            : AppColors.success,
        total: total,
        // The last day itself still counts.
        left: left == 0 ? 1 : left,
      ),
    };
  }

  /// Null when there is nothing to count.
  final String? number;
  final String word;
  final String? under;
  final String status;
  final Color statusColor;
  final int total;
  final int left;
  final bool paused;
}

/// How much of the plan is left, as a dial: large with everything on it for
/// the home screen, smaller with only the number for the plan itself. An
/// empty one when there is no plan.
class PlanDial extends ConsumerWidget {
  const PlanDial({super.key, required this.membership, this.small = false});

  final Membership? membership;
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final standing = switch (membership) {
      final membership? => PlanStanding.of(l10n, ref.watch(dateTextProvider), today, membership),
      null => PlanStanding(word: l10n.gaugeNoPlan, under: l10n.gaugeNoPlanHint, status: ''),
    };
    final counts = standing.number != null && !standing.paused;
    return Dial(
      size: small ? 136 : 236,
      total: standing.total,
      left: standing.left,
      color: standing.paused ? AppColors.markPaused : null,
      semanticLabel: counts ? l10n.daysLeftOf(standing.left, standing.total) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (standing.number case final number?)
            Text(
              number,
              style: small
                  ? textTheme.displayMedium?.copyWith(fontSize: 42, height: 38 / 42, letterSpacing: 42 * -0.035)
                  : textTheme.displayLarge,
            ),
          SizedBox(height: small ? 3 : 8),
          Text(
            standing.word,
            textAlign: TextAlign.center,
            style: standing.number == null && !small
                ? textTheme.headlineMedium
                : small
                ? textTheme.labelMedium
                : textTheme.titleSmall,
          ),
          if (standing.under case final under? when !small)
            Text(under, textAlign: TextAlign.center, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}
