import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../core/paged_list.dart';
import '../../../core/staff_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../domain/requests.dart';
import '../domain/rota.dart';
import 'requests_repository.dart';
import 'shifts_repository.dart';

/// Everyone's shifts, the hours they worked, and when they came and went
/// (the gym platform's ADR 0079): owners and managers set and correct them,
/// accountants look. Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s.
final class RotaRepository {
  const RotaRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// The week [day] is in, at one branch or all of the staff member's.
  Future<RotaWeek> week(LocalDate day, {int? branchId}) async {
    final response = await _api.get(_path('/rota'), query: {'day': day.toIso(), 'branch_id': ?branchId});
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      return RotaWeek(
        startsOn: LocalDate.parse(json.field<String>('starts_on')),
        endsOn: LocalDate.parse(json.field<String>('ends_on')),
        lastDay: LocalDate.parse(json.field<String>('last_day')),
        people: [
          for (final each in json.objects('data'))
            RotaPerson(
              person: shiftPersonFromJson(each),
              minutes: each.field<int>('minutes'),
              shifts: [for (final shift in each.objects('shifts')) shiftFromJson(shift)],
              timeOff: [
                for (final off in each.objects('time_off'))
                  RotaTimeOff(
                    id: off.field<int>('id'),
                    startsOn: LocalDate.parse(off.field<String>('starts_on')),
                    endsOn: LocalDate.parse(off.field<String>('ends_on')),
                    kind: LeaveKind.of(off.optional<String>('kind')),
                    reason: off.optional<String>('reason'),
                  ),
              ],
            ),
        ],
      );
    });
  }

  /// The hours someone usually works, which their shifts are made from.
  Future<List<WeekdayHours>> usualWeek(int staffId) async {
    final response = await _api.get(_path('/staff/$staffId/week'));
    return readResponse(
      () => [
        for (final hours in (response! as Map<String, dynamic>).objects('data'))
          (
            weekday: hours.field<int>('weekday'),
            branchId: hours.field<int>('branch_id'),
            startsAt: hours.field<String>('starts_at'),
            endsAt: hours.field<String>('ends_at'),
          ),
      ],
    );
  }

  /// Replaces their whole week. Their shifts to come follow it, but for days
  /// changed by hand.
  Future<void> setUsualWeek(int staffId, List<WeekdayHours> week) => _api.put(
    _path('/staff/$staffId/week'),
    body: {
      'hours': [
        for (final hours in week)
          {'weekday': hours.weekday, 'branch_id': hours.branchId, 'starts_at': hours.startsAt, 'ends_at': hours.endsAt},
      ],
    },
  );

  /// Sets what someone works on one [day] alone, nothing when [hours] is
  /// empty. Shifts that have started stay.
  Future<void> setDay(int staffId, LocalDate day, List<WorkHours> hours, {String? note}) => _api.put(
    _path('/staff/$staffId/shifts'),
    body: {
      'day': day.toIso(),
      'shifts': [
        for (final each in hours) {'branch_id': each.branchId, 'starts_at': each.startsAt, 'ends_at': each.endsAt},
      ],
      'note': ?_tidy(note),
    },
  );

  /// They aren't expected on the shift, or no longer count as missing.
  Future<void> takeOff(int shiftId, {String? note}) =>
      _api.post(_path('/shifts/$shiftId/take-off'), body: {'note': ?_tidy(note)});

  /// A day to come follows their week again, and a shift that had started is
  /// put back.
  Future<void> undo(int shiftId) => _api.post(_path('/shifts/$shiftId/undo'));

  /// Gives someone days off; their shifts on them go.
  Future<void> addTimeOff(
    int staffId, {
    required LeaveKind kind,
    required LocalDate startsOn,
    required LocalDate endsOn,
    String? reason,
  }) => _api.post(
    _path('/staff/$staffId/time-off'),
    body: {'kind': kind.name, 'starts_on': startsOn.toIso(), 'ends_on': endsOn.toIso(), 'reason': ?_tidy(reason)},
  );

  /// They work on those days again, as their week says.
  Future<void> removeTimeOff(int timeOffId) => _api.delete(_path('/staff-time-off/$timeOffId'));

  /// What everyone worked in the month [month] is in.
  Future<List<PersonHours>> hours(LocalDate month, {int? branchId}) async {
    final response = await _api.get(
      _path('/staff-hours'),
      query: {'month': month.toIso().substring(0, 7), 'branch_id': ?branchId},
    );
    return readResponse(
      () => [
        for (final each in (response! as Map<String, dynamic>).objects('data'))
          (
            person: shiftPersonFromJson(each),
            archived: each.optional<Map<String, dynamic>>('staff')?.optional<bool>('archived') ?? false,
            hours: monthHoursFromJson(each),
          ),
      ],
    );
  }

  /// When staff came and went, the latest first.
  Future<DeskPage<StaffTime>> times(TimesQuery query, {int page = 1}) async => deskPageFromJson(
    await _api.get(
      _path('/clock-ins'),
      query: {
        'status': ?query.filter.apiName,
        'staff_id': ?query.staffId,
        'branch_id': ?query.branchId,
        if (query.month case final month?) ...{
          'from': LocalDate(month.year, month.month, 1).toIso(),
          'to': LocalDate.of(DateTime(month.year, month.month + 1, 0)).toIso(),
        },
        'page': page,
      },
    ),
    _time,
  );

  /// Records when someone came and went who couldn't clock in, or came and
  /// is still in without [outAt].
  Future<void> recordTime({
    required int staffId,
    required int branchId,
    required DateTime inAt,
    required DateTime? outAt,
    required String reason,
  }) => _api.post(
    _path('/clock-ins'),
    body: {'staff_id': staffId, 'branch_id': branchId, ..._timesBody(inAt, outAt), 'reason': reason.trim()},
  );

  /// Puts a time right; what it was before is kept.
  Future<void> correctTime(int id, {required DateTime inAt, required DateTime? outAt, required String reason}) =>
      _api.patch(_path('/clock-ins/$id'), body: {..._timesBody(inAt, outAt), 'reason': reason.trim()});

  /// Removes one made by mistake: it counts nowhere, and stays on record.
  Future<void> removeTime(int id, {required String reason}) =>
      _api.post(_path('/clock-ins/$id/remove'), body: {'reason': reason.trim()});

  static Map<String, Object?> _timesBody(DateTime inAt, DateTime? outAt) => {
    'clocked_in_at': _moment(inAt),
    'clocked_out_at': outAt == null ? null : _moment(outAt),
  };

  /// `2026-10-14T05:00:00+00:00`: the API takes no fractions, nor a `Z`.
  static String _moment(DateTime at) => '${at.toUtc().toIso8601String().substring(0, 19)}+00:00';
}

String? _tidy(String? text) => switch (text?.trim()) {
  null || '' => null,
  final text => text,
};

StaffTime _time(Map<String, dynamic> json) {
  final staff = json.optional<Map<String, dynamic>>('staff');
  return StaffTime(
    id: json.field<int>('id'),
    staff: (id: staff?.optional<int>('id') ?? 0, name: staff?.optional<String>('name') ?? ''),
    branch: shiftBranchFromJson(json.field<Map<String, dynamic>>('branch')),
    inAt: momentFromJson(json, 'clocked_in_at'),
    outAt: optionalMomentFromJson(json, 'clocked_out_at'),
    minutes: json.optional<int>('minutes'),
    shift: switch (json.optional<Map<String, dynamic>>('shift')) {
      final shift? => (startsAt: momentFromJson(shift, 'starts_at'), endsAt: momentFromJson(shift, 'ends_at')),
      null => null,
    },
    toCheck: json.optional<bool>('to_check') ?? false,
    recordedBy: json.optional<Map<String, dynamic>>('recorded_by')?.optional<String>('name'),
    removed: json.optional<bool>('removed') ?? false,
    changes: [
      for (final change in json.objects('changes'))
        TimeChange(
          by: change.optional<String>('by') ?? '',
          reason: change.optional<String>('reason') ?? '',
          at: optionalMomentFromJson(change, 'at'),
          wasInAt: optionalMomentFromJson(change, 'was_in_at'),
          wasOutAt: optionalMomentFromJson(change, 'was_out_at'),
          inAt: optionalMomentFromJson(change, 'in_at'),
          outAt: optionalMomentFromJson(change, 'out_at'),
        ),
    ],
  );
}

final rotaRepositoryProvider = Provider<RotaRepository>(
  (ref) => RotaRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// Whom the signed-in staff member may plan and correct, as the API's
/// policies say.
final class RotaRights {
  const RotaRights({this.sees = false, this.starts = false, this.isOwner = false, this.manages = const {}});

  /// Owners, managers and accountants see everyone's shifts and hours.
  final bool sees;

  /// Whether the gym still plans shifts. One only finishing with them just
  /// corrects what has passed.
  final bool starts;
  final bool isOwner;

  /// The roles of those a manager may change, by staff id, themselves too.
  /// Owners may change everyone.
  final Map<int, String> manages;

  bool _isManaged(int staffId) => isOwner || manages.containsKey(staffId);

  /// Set the person's week, the days to come and their time off.
  bool mayPlan(int staffId) => starts && _isManaged(staffId);

  /// Change what counts of what has passed: a manager never for themselves,
  /// the only manager among those they manage.
  bool mayCorrect(int staffId) => isOwner || (_isManaged(staffId) && manages[staffId] != 'manager');

  /// Record a time for someone they may correct.
  bool get mayRecord => starts && (isOwner || manages.isNotEmpty);
}

/// The staff list doesn't say who the signed-in manager is, nor whom they
/// manage; the days of leave are given for just those (ADR 0085).
final rotaRightsProvider = Provider.autoDispose<RotaRights>((ref) {
  final role = ref.watch(deskSessionProvider.select((session) => session is DeskSignedIn ? session.gym?.role : null));
  final package = ref.watch(deskPackageProvider);
  if (!package.shows(DeskFeature.shifts) || !ref.watch(deskRolesProvider).maySeeRota) return const RotaRights();
  final managed = role == 'manager' ? ref.watch(everyonesLeaveProvider(null)).value : null;
  return RotaRights(
    sees: true,
    starts: package.starts(DeskFeature.shifts),
    isOwner: role == 'owner',
    manages: {for (final leave in managed?.people ?? const <PersonLeave>[]) leave.person.id: leave.person.role},
  );
});

/// A week of the rota, by its Monday; null is every branch of theirs.
typedef RotaQuery = ({LocalDate monday, int? branchId});

final rotaProvider = FutureProvider.autoDispose.family<RotaWeek, RotaQuery>(
  (ref, query) => ref.read(rotaRepositoryProvider).week(query.monday, branchId: query.branchId),
);

final usualWeekProvider = FutureProvider.autoDispose.family<List<WeekdayHours>, int>(
  (ref, staffId) => ref.read(rotaRepositoryProvider).usualWeek(staffId),
);

/// Everyone on the staff, with the branches they work at, for owners and
/// managers.
final rotaStaffProvider = FutureProvider.autoDispose<List<DeskStaffMember>>(
  (ref) => readStaff(ref.watch(apiClientProvider), ref.read(deskSessionProvider)),
);

/// What everyone worked, by the first day of the month.
typedef HoursQuery = ({LocalDate month, int? branchId});

final staffHoursProvider = FutureProvider.autoDispose.family<List<PersonHours>, HoursQuery>(
  (ref, query) => ref.read(rotaRepositoryProvider).hours(query.month, branchId: query.branchId),
);

typedef TimesQuery = ({TimesFilter filter, int? staffId, int? branchId, LocalDate? month});

final class StaffTimePages extends PagedNotifier<StaffTime> {
  StaffTimePages(this.query);

  final TimesQuery query;

  @override
  Future<DeskPage<StaffTime>> fetch(int page) => ref.read(rotaRepositoryProvider).times(query, page: page);
}

final staffTimesProvider = NotifierProvider.autoDispose.family<StaffTimePages, PagedList<StaffTime>, TimesQuery>(
  StaffTimePages.new,
);

/// Loads again everything that changing the rota or a time changes: their
/// own shifts, days of leave and swaps too.
void reloadRota(void Function(ProviderOrFamily provider) invalidate) {
  [rotaProvider, usualWeekProvider, staffHoursProvider, staffTimesProvider].forEach(invalidate);
  reloadRequests(invalidate);
}
