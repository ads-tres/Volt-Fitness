import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/gym_time.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../domain/shifts.dart';

/// The staff member's own shifts and hours, clocking in and out, and who is
/// in now (the gym platform's ADR 0079). Every call throws a [Failure]; the
/// API's refusals are [ValidationFailure]s.
final class ShiftsRepository {
  const ShiftsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// Their own shifts on the days from [from] to [to], soonest first. Without
  /// [to], as far ahead as shifts are made: four weeks. The API gives those
  /// up to 62 days back.
  Future<List<StaffShift>> mine({required LocalDate from, LocalDate? to}) async {
    final response = await _api.get(_path('/my-shifts'), query: {'from': from.toIso(), 'to': ?to?.toIso()});
    return readResponse(
      () => [for (final shift in (response! as Map<String, dynamic>).objects('data')) shiftFromJson(shift)],
    );
  }

  /// Their own hours in the month [month] is in, at every branch.
  Future<MonthHours> hours(LocalDate month) async {
    final data = dataObject(
      await _api.get(_path('/staff-hours/mine'), query: {'month': month.toIso().substring(0, 7)}),
    );
    return readResponse(() => monthHoursFromJson(data));
  }

  Future<ClockStatus> clockStatus() async {
    final data = dataObject(await _api.get(_path('/clock-in')));
    return readResponse(
      () => ClockStatus(
        clockedIn: switch (data.optional<Map<String, dynamic>>('clocked_in')) {
          final time? => _clockedTime(time),
          null => null,
        },
        branches: [for (final branch in data.objects('branches')) shiftBranchFromJson(branch)],
        shift: switch (data.optional<Map<String, dynamic>>('shift')) {
          final shift? => (
            id: shift.field<int>('id'),
            branch: shiftBranchFromJson(shift.field<Map<String, dynamic>>('branch')),
            startsAt: momentFromJson(shift, 'starts_at'),
            endsAt: momentFromJson(shift, 'ends_at'),
          ),
          null => null,
        },
      ),
    );
  }

  /// Clocks in with the [code] the branch's screen shows now. The code
  /// changes every minute, so it is sent once and never kept.
  Future<ClockedTime> clockIn({required int branchId, required String code}) async {
    final data = dataObject(await _api.post(_path('/clock-in'), body: {'branch_id': branchId, 'code': code}));
    return readResponse(() => _clockedTime(data));
  }

  /// Clocks out with the [code] at the branch they are in at.
  Future<ClockedTime> clockOut({required String code}) async {
    final data = dataObject(await _api.post(_path('/clock-out'), body: {'code': code}));
    return readResponse(() => _clockedTime(data));
  }

  /// Who is in at every branch the staff member works at.
  Future<StaffInNow> inNow() async {
    final response = await _api.get(_path('/staff-in-now'));
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      return StaffInNow(
        people: [
          for (final each in json.objects('data'))
            (
              person: shiftPersonFromJson(each),
              branch: shiftBranchFromJson(each.field<Map<String, dynamic>>('branch')),
              since: momentFromJson(each, 'clocked_in_at'),
            ),
        ],
        late: json['late'] == null
            ? null
            : [
                for (final each in json.objects('late'))
                  (
                    shiftId: each.field<int>('shift_id'),
                    person: shiftPersonFromJson(each),
                    branch: shiftBranchFromJson(each.field<Map<String, dynamic>>('branch')),
                    startsAt: momentFromJson(each, 'starts_at'),
                    endsAt: momentFromJson(each, 'ends_at'),
                  ),
              ],
      );
    });
  }
}

/// A shift as the rota and their own shifts give it.
StaffShift shiftFromJson(Map<String, dynamic> json) => StaffShift(
  id: json.field<int>('id'),
  day: LocalDate.parse(json.field<String>('day')),
  startsAt: momentFromJson(json, 'starts_at'),
  endsAt: momentFromJson(json, 'ends_at'),
  from: _gymClock(json.field<String>('starts_at')),
  until: _gymClock(json.field<String>('ends_at')),
  minutes: json.field<int>('minutes'),
  branch: shiftBranchFromJson(json.field<Map<String, dynamic>>('branch')),
  state: ShiftState.of(json.optional<String>('state')),
  cameAt: optionalMomentFromJson(json, 'came_at'),
  wentAt: optionalMomentFromJson(json, 'went_at'),
  minutesLate: json.optional<int>('minutes_late') ?? 0,
  minutesEarly: json.optional<int>('minutes_early') ?? 0,
  changed: json.optional<bool>('changed') ?? false,
  swappedWith: json.optional<String>('swapped_with'),
  note: json.optional<String>('note'),
);

/// `08:00` of `2026-10-14T08:00:00+03:00`, which comes with the gym's offset.
String _gymClock(String iso) {
  final time = GymTime.parse(iso);
  String two(int number) => '$number'.padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}';
}

ClockedTime _clockedTime(Map<String, dynamic> json) => ClockedTime(
  id: json.field<int>('id'),
  branch: shiftBranchFromJson(json.field<Map<String, dynamic>>('branch')),
  inAt: momentFromJson(json, 'clocked_in_at'),
  outAt: optionalMomentFromJson(json, 'clocked_out_at'),
  minutes: json.optional<int>('minutes'),
);

MonthHours monthHoursFromJson(Map<String, dynamic> json) {
  int read(String key) => json.optional<int>(key) ?? 0;
  return MonthHours(
    shifts: json.field<int>('shifts'),
    plannedMinutes: json.field<int>('planned_minutes'),
    workedMinutes: json.field<int>('worked_minutes'),
    extraMinutes: read('extra_minutes'),
    timesLate: read('times_late'),
    lateMinutes: read('late_minutes'),
    timesLeftEarly: read('times_left_early'),
    earlyMinutes: read('early_minutes'),
    missed: read('missed'),
    toCheck: read('to_check'),
  );
}

ShiftBranch shiftBranchFromJson(Map<String, dynamic> json) =>
    (id: json.field<int>('id'), name: json.optional<String>('name') ?? '');

/// The `staff` of [json], which is null for someone removed since.
ShiftPerson shiftPersonFromJson(Map<String, dynamic> json) {
  final staff = json.optional<Map<String, dynamic>>('staff') ?? const <String, dynamic>{};
  return (
    id: staff.optional<int>('id') ?? 0,
    name: staff.optional<String>('name') ?? '',
    role: staff.optional<String>('role') ?? '',
  );
}

DateTime momentFromJson(Map<String, dynamic> json, String key) => DateTime.parse(json.field<String>(key)).toUtc();

DateTime? optionalMomentFromJson(Map<String, dynamic> json, String key) => switch (json.optional<String>(key)) {
  final moment? => DateTime.parse(moment).toUtc(),
  null => null,
};

final shiftsRepositoryProvider = Provider<ShiftsRepository>(
  (ref) => ShiftsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// Whether the staff member is in, for the clock in the top bar and on My
/// shifts. Null at a gym without shifts. It belongs to who is signed in, at
/// their gym, so it is never the last person's on a shared desk phone.
final clockStatusProvider = FutureProvider.autoDispose<ClockStatus?>((ref) async {
  final who = ref.watch(
    deskSessionProvider.select((session) => session is DeskSignedIn ? (session.name, session.gym?.slug) : null),
  );
  final hasShifts = ref.watch(deskPackageProvider.select((package) => package.shows(DeskFeature.shifts)));
  if (who?.$2 == null || !hasShifts) return null;
  return ref.read(shiftsRepositoryProvider).clockStatus();
});

typedef ShiftDays = ({LocalDate from, LocalDate? to});

final myShiftsProvider = FutureProvider.autoDispose.family<List<StaffShift>, ShiftDays>(
  (ref, days) => ref.read(shiftsRepositoryProvider).mine(from: days.from, to: days.to),
);

/// By the first day of the month.
final myHoursProvider = FutureProvider.autoDispose.family<MonthHours, LocalDate>(
  (ref, month) => ref.read(shiftsRepositoryProvider).hours(month),
);

final staffInNowProvider = FutureProvider.autoDispose<StaffInNow>((ref) => ref.read(shiftsRepositoryProvider).inNow());

/// Loads again everything someone clocking in or out changes.
void reloadShifts(void Function(ProviderOrFamily provider) invalidate) =>
    [clockStatusProvider, myShiftsProvider, myHoursProvider, staffInNowProvider].forEach(invalidate);
