import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/visit.dart';

/// One visit: whether the member was let in, the day, the branch or why
/// they weren't, and the time.
class VisitRow extends ConsumerWidget {
  const VisitRow({super.key, required this.visit, this.lineAbove = false});

  final Visit visit;
  final bool lineAbove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final day = LocalDate.of(visit.checkedInAt.toLocal());
    final allowed = visit.result == VisitResult.allowed;
    final result = allowed ? l10n.visitCheckedIn : l10n.visitDenied;

    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 10),
      lineAbove: lineAbove,
      child: Row(
        children: [
          Tooltip(
            message: result,
            child: Semantics(label: result, child: allowed ? const IconCircle.success() : const IconCircle.attention()),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(visitDayLabel(l10n, dates, day, ref.watch(todayProvider)), style: textTheme.titleSmall),
                const SizedBox(height: 1),
                Text(visit.branch.name, style: textTheme.bodySmall),
                if (!allowed)
                  Text(
                    l10n.visitDeniedFor(denialReason(l10n, visit.reasonCode)),
                    style: textTheme.bodySmall?.copyWith(color: AppColors.attention),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            dates.time(visit.checkedInAt),
            style: textTheme.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

/// "Today", "Yesterday" or "Mon, Oct 12".
String visitDayLabel(AppLocalizations l10n, DateText dates, LocalDate day, LocalDate today) =>
    switch (day.daysUntil(today)) {
      0 => l10n.today,
      1 => l10n.yesterday,
      _ => dates.weekdayDate(day),
    };

/// Why the front desk turned the member away, from the API's reason code
/// (the members-app contract lists them). QR problems and anything new get
/// the general reason.
String denialReason(AppLocalizations l10n, String? reasonCode) => switch (reasonCode) {
  'MEMBERSHIP_EXPIRED' || 'MEMBERSHIP_NONE' => l10n.reasonMembershipExpired,
  'MEMBERSHIP_FROZEN' => l10n.reasonMembershipFrozen,
  'OUTSIDE_HOURS' => l10n.reasonOutsideHours,
  'BRANCH_NOT_ALLOWED' => l10n.reasonBranchNotAllowed,
  'VISITS_USED_UP' => l10n.reasonNoVisitsRemaining,
  'ALREADY_CHECKED_IN' => l10n.reasonAlreadyCheckedIn,
  _ => l10n.reasonOther,
};
