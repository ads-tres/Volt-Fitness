import '../../../../core/time/local_date.dart';

/// Where a shift stands, worked out by the API from the clock-ins (the gym
/// platform's ADR 0079).
enum ShiftState {
  toCome('to_come'),

  /// It is going on, and they still haven't come.
  late('late'),

  /// They are in.
  inside('in'),

  /// They came and went again, and it is still going on.
  out('out'),
  worked('worked'),
  missed('missed'),

  /// Taken off the rota: they aren't expected. Only the rota shows these.
  off('off'),

  /// They didn't clock in, but no screen at the branch showed a code. Also
  /// what a newer API may add, of which there is nothing to say.
  notChecked('not_checked');

  const ShiftState(this.apiName);

  factory ShiftState.of(String? apiName) =>
      values.firstWhere((state) => state.apiName == apiName, orElse: () => notChecked);

  final String apiName;
}

typedef ShiftBranch = ({int id, String name});

/// One person's shift, and how it went: the staff member's own, or anyone's
/// on the rota.
final class StaffShift {
  const StaffShift({
    required this.id,
    required this.day,
    required this.startsAt,
    required this.endsAt,
    required this.minutes,
    required this.branch,
    required this.state,
    this.from = '',
    this.until = '',
    this.cameAt,
    this.wentAt,
    this.minutesLate = 0,
    this.minutesEarly = 0,
    this.changed = false,
    this.swappedWith,
    this.note,
  });

  final int id;

  /// The gym's day it starts on; it may end the next morning.
  final LocalDate day;

  /// In UTC, as [endsAt], [cameAt] and [wentAt].
  final DateTime startsAt;
  final DateTime endsAt;

  /// The same as the gym's clock shows them, `08:00`, as the rota is set.
  final String from;
  final String until;
  final int minutes;
  final ShiftBranch branch;
  final ShiftState state;
  final DateTime? cameAt;
  final DateTime? wentAt;

  /// 0 when the gym lets that many pass.
  final int minutesLate;
  final int minutesEarly;

  /// Someone changed this day by hand, so it differs from their week.
  final bool changed;
  final String? swappedWith;
  final String? note;

  bool isOverAt(DateTime now) => !endsAt.isAfter(now);
  bool hasStartedAt(DateTime now) => !startsAt.isAfter(now);
  bool get isOff => state == ShiftState.off;
}

/// What someone worked in a month. A shift counts once it is over,
/// and time in once they clocked out.
final class MonthHours {
  const MonthHours({
    required this.shifts,
    required this.plannedMinutes,
    required this.workedMinutes,
    required this.extraMinutes,
    required this.timesLate,
    required this.lateMinutes,
    required this.timesLeftEarly,
    required this.earlyMinutes,
    required this.missed,
    required this.toCheck,
  });

  final int shifts;
  final int plannedMinutes;
  final int workedMinutes;

  /// Worked outside any shift, part of [workedMinutes].
  final int extraMinutes;
  final int timesLate;
  final int lateMinutes;
  final int timesLeftEarly;
  final int earlyMinutes;
  final int missed;

  /// Times closed for them because they forgot to clock out, which an owner
  /// or manager still has to check.
  final int toCheck;
}

/// When the staff member came, and went once they have.
final class ClockedTime {
  const ClockedTime({required this.id, required this.branch, required this.inAt, this.outAt, this.minutes});

  final int id;
  final ShiftBranch branch;

  /// In UTC, as [outAt].
  final DateTime inAt;
  final DateTime? outAt;
  final int? minutes;
}

/// A shift going on, or starting within two hours.
typedef ShiftNow = ({int id, ShiftBranch branch, DateTime startsAt, DateTime endsAt});

/// Whether the staff member is in, and where they could clock in.
final class ClockStatus {
  const ClockStatus({this.clockedIn, this.branches = const [], this.shift});

  final ClockedTime? clockedIn;

  /// Those of their branches where a screen shows the code.
  final List<ShiftBranch> branches;
  final ShiftNow? shift;

  bool get isIn => clockedIn != null;

  /// Whether there is anything to clock: the gym has a screen for them, or
  /// they are in and still have to clock out.
  bool get canClock => isIn || branches.isNotEmpty;

  /// The branch to clock in at: their shift's, else the one the desk is at,
  /// else the only one. Null when they have to choose.
  int? branchFor(int? deskBranchId) {
    bool hasScreen(int? id) => branches.any((branch) => branch.id == id);
    if (hasScreen(shift?.branch.id)) return shift!.branch.id;
    if (hasScreen(deskBranchId)) return deskBranchId;
    return branches.length == 1 ? branches.single.id : null;
  }
}

/// Someone on the gym's staff, as the shifts name them.
typedef ShiftPerson = ({int id, String name, String role});

typedef PersonIn = ({ShiftPerson person, ShiftBranch branch, DateTime since});
typedef PersonLate = ({int shiftId, ShiftPerson person, ShiftBranch branch, DateTime startsAt, DateTime endsAt});

/// Who is clocked in at the staff member's branches.
final class StaffInNow {
  const StaffInNow({required this.people, this.late});

  final List<PersonIn> people;

  /// Who hasn't come for a shift going on. Null for those who may not see
  /// it: receptionists and trainers.
  final List<PersonLate>? late;
}
