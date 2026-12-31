import '../../../../core/time/local_date.dart';
import 'requests.dart';
import 'shifts.dart';

/// The Monday of the week [day] is in; the gym's weeks start on it.
LocalDate mondayOf(LocalDate day) => day.addDays(1 - day.toDateTime().weekday);

/// Hours at a branch, `08:00` to `16:00` by the gym's clock. Ending earlier
/// than they start, they run into the next morning.
typedef WorkHours = ({int branchId, String startsAt, String endsAt});

/// The same, on every [weekday]: 1 is Monday.
typedef WeekdayHours = ({int weekday, int branchId, String startsAt, String endsAt});

int minutesOfClock(String time) {
  final [hour, minute] = time.split(':').map(int.parse).toList();
  return hour * 60 + minute;
}

String clockOfMinutes(int minutes) =>
    '${(minutes ~/ 60 % 24).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// How long the hours last, none when they end as they start.
int minutesBetween(String startsAt, String endsAt) => (minutesOfClock(endsAt) - minutesOfClock(startsAt)) % (24 * 60);

bool runsOvernight(String startsAt, String endsAt) => minutesOfClock(endsAt) < minutesOfClock(startsAt);

/// Hours someone works on several weekdays alike, as their usual week is
/// set: 08:00 to 16:00 on every weekday is one of these.
final class HoursOnDays {
  const HoursOnDays({required this.weekdays, required this.hours});

  final Set<int> weekdays;
  final WorkHours hours;

  int get minutes => weekdays.length * minutesBetween(hours.startsAt, hours.endsAt);

  /// [week] with the weekdays that have the same hours together.
  static List<HoursOnDays> group(List<WeekdayHours> week) {
    final byHours = <WorkHours, Set<int>>{};
    for (final each in week) {
      final hours = (branchId: each.branchId, startsAt: each.startsAt, endsAt: each.endsAt);
      byHours.putIfAbsent(hours, () => {}).add(each.weekday);
    }
    return [
      for (final MapEntry(key: hours, value: weekdays) in byHours.entries)
        HoursOnDays(weekdays: weekdays, hours: hours),
    ];
  }

  static List<WeekdayHours> spread(List<HoursOnDays> week) => [
    for (final HoursOnDays(:weekdays, :hours) in week)
      for (final weekday in weekdays.toList()..sort())
        (weekday: weekday, branchId: hours.branchId, startsAt: hours.startsAt, endsAt: hours.endsAt),
  ];
}

/// Days someone is off, both included.
final class RotaTimeOff {
  const RotaTimeOff({required this.id, required this.startsOn, required this.endsOn, this.kind, this.reason});

  /// A trainer's is one of their Trainer hours' time off, which is removed
  /// there.
  final int id;
  final LocalDate startsOn;
  final LocalDate endsOn;

  /// Null, as [reason], for those who don't manage the person.
  final LeaveKind? kind;
  final String? reason;

  bool covers(LocalDate day) => startsOn.compareTo(day) <= 0 && endsOn.compareTo(day) >= 0;
}

/// One person's week on the rota.
final class RotaPerson {
  const RotaPerson({required this.person, required this.minutes, this.shifts = const [], this.timeOff = const []});

  final ShiftPerson person;

  /// What their shifts of the week come to.
  final int minutes;

  /// Soonest first, those taken off the rota too.
  final List<StaffShift> shifts;
  final List<RotaTimeOff> timeOff;

  List<StaffShift> shiftsOn(LocalDate day) => shifts.where((shift) => shift.day == day).toList();
  RotaTimeOff? timeOffOn(LocalDate day) => timeOff.where((off) => off.covers(day)).firstOrNull;
}

/// Who works when, a week at a time.
final class RotaWeek {
  const RotaWeek({required this.startsOn, required this.endsOn, required this.lastDay, required this.people});

  final LocalDate startsOn;
  final LocalDate endsOn;

  /// Shifts are made until this day, four weeks ahead.
  final LocalDate lastDay;

  /// Everyone at the branches, by name.
  final List<RotaPerson> people;
}

/// What someone worked in a month. [archived] once they left the staff.
typedef PersonHours = ({ShiftPerson person, bool archived, MonthHours hours});

/// What a list of times can be narrowed to. Those removed show only when
/// asked for.
enum TimesFilter {
  all(null),
  toCheck('to_check'),
  stillIn('in'),
  byHand('by_hand'),
  removed('removed');

  const TimesFilter(this.apiName);

  final String? apiName;
}

/// One correction of when someone came or went, which is never changed.
/// Without times before, it was recorded by hand; without times after, it
/// was removed.
final class TimeChange {
  const TimeChange({
    required this.by,
    required this.reason,
    this.at,
    this.wasInAt,
    this.wasOutAt,
    this.inAt,
    this.outAt,
  });

  final String by;
  final String reason;
  final DateTime? at;
  final DateTime? wasInAt;
  final DateTime? wasOutAt;
  final DateTime? inAt;
  final DateTime? outAt;
}

/// When one of the staff came and went (the gym platform's ADR 0079). The
/// moments are in UTC.
final class StaffTime {
  const StaffTime({
    required this.id,
    required this.staff,
    required this.branch,
    required this.inAt,
    this.outAt,
    this.minutes,
    this.shift,
    this.toCheck = false,
    this.recordedBy,
    this.removed = false,
    this.changes = const [],
  });

  final int id;
  final Colleague staff;
  final ShiftBranch branch;
  final DateTime inAt;

  /// Null while they are in.
  final DateTime? outAt;
  final int? minutes;

  /// The shift it was for, or null for extra time.
  final ({DateTime startsAt, DateTime endsAt})? shift;

  /// Closed for someone who forgot to clock out: when they went is to be
  /// checked.
  final bool toCheck;

  /// Who recorded it by hand.
  final String? recordedBy;
  final bool removed;

  /// The oldest first.
  final List<TimeChange> changes;

  /// Closed without hours, as nobody knows when they went.
  bool get isEndUnknown => toCheck && (minutes ?? 0) == 0;
  bool get isCorrected => !removed && changes.length > (recordedBy == null ? 0 : 1);
}
