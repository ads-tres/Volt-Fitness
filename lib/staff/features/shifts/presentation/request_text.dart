import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../scan/presentation/check_in_result.dart';
import '../domain/requests.dart';
import 'shift_text.dart';

String leaveKindName(AppLocalizations l10n, LeaveKind kind) => switch (kind) {
  LeaveKind.annual => l10n.leaveAnnual,
  LeaveKind.sick => l10n.leaveSick,
  LeaveKind.unpaid => l10n.leaveUnpaid,
  LeaveKind.other => l10n.leaveOther,
};

/// "Dec 9, 2026", or "Dec 9, 2026 – Dec 12, 2026".
String leaveDaysText(DateText dates, LocalDate startsOn, LocalDate endsOn) =>
    startsOn == endsOn ? dates.date(startsOn) : '${dates.date(startsOn)} – ${dates.date(endsOn)}';

(String, Color) leaveStatusText(AppLocalizations l10n, LeaveStatus status) => switch (status) {
  LeaveStatus.waiting => (l10n.requestWaiting, offlineColor),
  LeaveStatus.approved => (l10n.requestApproved, CheckInResultView.letInColor),
  LeaveStatus.refused => (l10n.requestRefused, AppColors.attention),
  LeaveStatus.withdrawn => (l10n.requestTakenBack, AppColors.textSecondary),
  LeaveStatus.unknown => (l10n.statusUnknown, AppColors.textSecondary),
};

/// What a request means, a line for each thing to know, and whether it is a
/// warning.
List<(String, bool)> leaveMeaningLines(AppLocalizations l10n, DateText dates, LeaveMeaning meaning) => [
  (
    [
      l10n.timeOffTakes(meaning.days),
      if (meaning.minutes > 0) l10n.timeOffShifts(durationText(l10n, meaning.minutes)),
    ].join(' '),
    false,
  ),
  for (final (:endsOn, :left) in meaning.leftAfter)
    left < 0
        ? (l10n.timeOffOver(-left, dates.date(endsOn)), true)
        : (l10n.timeOffLeftAfter(left, dates.date(endsOn)), false),
  if (meaning.sessions > 0) (l10n.timeOffSessions(meaning.sessions), true),
  if (meaning.classes > 0) (l10n.timeOffClasses(meaning.classes), true),
  if (meaning.othersOff case final names?)
    (names.isEmpty ? l10n.timeOffNobodyOff : l10n.timeOffAlsoOff(names.join(', ')), false),
];

(String, Color) swapStatusText(AppLocalizations l10n, SwapStatus status) => switch (status) {
  SwapStatus.asked => (l10n.swapAsked, offlineColor),
  SwapStatus.accepted => (l10n.swapAccepted, offlineColor),
  SwapStatus.approved => (l10n.requestApproved, CheckInResultView.letInColor),
  SwapStatus.declined => (l10n.swapDeclined, AppColors.attention),
  SwapStatus.refused => (l10n.requestRefused, AppColors.attention),
  SwapStatus.withdrawn => (l10n.requestTakenBack, AppColors.textSecondary),
  SwapStatus.lapsed => (l10n.swapLapsed, AppColors.textSecondary),
  SwapStatus.unknown => (l10n.statusUnknown, AppColors.textSecondary),
};

/// "Fri, Oct 16 · 8:00 AM – 4:00 PM · Main Branch".
String swapShiftText(DateText dates, SwapShift shift) =>
    [dates.weekdayDate(shift.day), shiftHoursText(dates, shift.startsAt, shift.endsAt), shift.branch.name].join(' · ');

/// On whose word an open swap waits, beside the shift it is about.
String swapWaitingText(AppLocalizations l10n, ShiftSwap swap) => switch (swap) {
  ShiftSwap(status: SwapStatus.accepted) => l10n.swapWaitsApproval,
  ShiftSwap(canAccept: true) => l10n.swapWaitsForYou,
  ShiftSwap(colleague: final colleague?) => l10n.swapWaitsFor(colleague.name),
  _ => l10n.swapOffered,
};
