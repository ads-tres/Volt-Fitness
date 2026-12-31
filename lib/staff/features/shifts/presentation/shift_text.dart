import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../scan/presentation/check_in_result.dart';
import '../domain/shifts.dart';

/// "8 h", "45 min" or "7 h 30 min".
String durationText(AppLocalizations l10n, int minutes) => switch ((minutes ~/ 60, minutes % 60)) {
  (0, final rest) => l10n.trainingMinutes(rest),
  (final hours, 0) => l10n.durationHours(hours),
  (final hours, final rest) => l10n.durationHoursMinutes(hours, rest),
};

/// "8:00 AM – 4:00 PM".
String shiftHoursText(DateText dates, DateTime startsAt, DateTime endsAt) =>
    '${dates.time(startsAt)} – ${dates.time(endsAt)}';

/// Since when they are in, or the shift to clock in for.
String clockText(AppLocalizations l10n, DateText dates, ClockStatus status) =>
    switch ((status.clockedIn, status.shift)) {
      (final time?, _) => l10n.clockInAtSince(time.branch.name, dates.time(time.inAt)),
      (_, final shift?) => l10n.clockYourShift(shiftHoursText(dates, shift.startsAt, shift.endsAt), shift.branch.name),
      _ => l10n.clockNoShift,
    };

/// How a shift stands, or null when there is nothing
/// to say: it is to come, went as it should, or wasn't checked.
(String, Color)? shiftStanding(AppLocalizations l10n, StaffShift shift) {
  final late = shift.minutesLate > 0 ? l10n.shiftLateBy(durationText(l10n, shift.minutesLate)) : null;
  final early = shift.minutesEarly > 0 ? l10n.shiftEarlyBy(durationText(l10n, shift.minutesEarly)) : null;
  return switch (shift.state) {
    ShiftState.late => (l10n.shiftNotInYet, AppColors.attention),
    ShiftState.missed => (l10n.shiftMissed, AppColors.attention),
    ShiftState.off => (l10n.rotaOff, AppColors.textSecondary),
    ShiftState.inside when late != null => (late, offlineColor),
    ShiftState.inside => (l10n.shiftIn, CheckInResultView.letInColor),
    ShiftState.out => (l10n.shiftGoneOut, offlineColor),
    ShiftState.worked when late != null || early != null => ([?late, ?early].join(' · '), offlineColor),
    ShiftState.worked || ShiftState.toCome || ShiftState.notChecked => null,
  };
}

/// A staff role as the API names it, in words; a new one as it comes.
String staffRoleName(AppLocalizations l10n, String role) => switch (role) {
  'owner' => l10n.roleOwner,
  'manager' => l10n.roleManager,
  'receptionist' => l10n.roleReceptionist,
  'trainer' => l10n.roleTrainer,
  'accountant' => l10n.roleAccountant,
  _ => role,
};
