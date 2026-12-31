import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../core/paged_list.dart';
import '../../training/data/desk_training_repository.dart';
import '../../training/data/trainers_repository.dart';
import '../domain/requests.dart';
import 'shifts_repository.dart';

/// Time off the staff ask for, the days of leave they have left, and
/// swapping shifts (the gym platform's ADR 0085). Every call throws a
/// [Failure]; the API's refusals are [ValidationFailure]s.
final class RequestsRepository {
  const RequestsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// Their own requests and those of the staff they manage: the ones waiting
  /// first, then the newest.
  Future<DeskPage<LeaveRequest>> timeOff({int page = 1}) async =>
      deskPageFromJson(await _api.get(_path('/leave-requests'), query: {'page': page}), _leaveRequest);

  Future<LeaveRequestDetail> oneTimeOff(int id) async {
    final data = dataObject(await _api.get(_path('/leave-requests/$id')));
    return readResponse(
      () => (
        request: _leaveRequest(data),
        meaning: LeaveMeaning(
          days: data.field<int>('days'),
          minutes: data.optional<int>('minutes') ?? 0,
          leftAfter: [
            for (final year in data.objects('left_after'))
              (endsOn: LocalDate.parse(year.field<String>('ends_on')), left: year.field<int>('left')),
          ],
          sessions: data.optional<int>('sessions') ?? 0,
          classes: data.optional<int>('classes') ?? 0,
          othersOff: data.optional<List<dynamic>>('others_off')?.whereType<String>().toList(),
        ),
      ),
    );
  }

  /// Asks for the days from [startsOn] to [endsOn] off, both included.
  Future<LeaveRequest> askForTimeOff({
    required LeaveKind kind,
    required LocalDate startsOn,
    required LocalDate endsOn,
    String? reason,
  }) async {
    final data = dataObject(
      await _api.post(
        _path('/leave-requests'),
        body: {'kind': kind.name, 'starts_on': startsOn.toIso(), 'ends_on': endsOn.toIso(), 'reason': ?_tidy(reason)},
      ),
    );
    return readResponse(() => _leaveRequest(data));
  }

  /// Takes back a request nobody answered yet.
  Future<void> withdrawTimeOff(int id) => _api.post(_path('/leave-requests/$id/withdraw'));

  /// Approving a trainer's cancels their sessions on those days too, and the
  /// members are told.
  Future<void> approveTimeOff(int id) => _api.post(_path('/leave-requests/$id/approve'));

  /// Refuses it, with a [note] the person sees.
  Future<void> refuseTimeOff(int id, {String? note}) =>
      _api.post(_path('/leave-requests/$id/refuse'), body: {'note': ?_tidy(note)});

  /// Their own days of leave in the leave year [day] is in, or today.
  Future<LeaveBalance> myLeave({LocalDate? day}) async {
    final response = await _api.get(_path('/leave/mine'), query: {'day': ?day?.toIso()});
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      return _balance(json, json.field<Map<String, dynamic>>('data'));
    });
  }

  /// The days of leave of everyone they manage, and their own.
  Future<LeaveYear> everyonesLeave({LocalDate? day}) async {
    final response = await _api.get(_path('/leave'), query: {'day': ?day?.toIso()});
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      return (
        startsOn: LocalDate.parse(json.field<String>('starts_on')),
        endsOn: LocalDate.parse(json.field<String>('ends_on')),
        people: [
          for (final each in json.objects('data')) (person: shiftPersonFromJson(each), balance: _balance(json, each)),
        ],
      );
    });
  }

  /// Gives one person [daysAYear] annual days every year, or what everyone
  /// has when null, and [extraDays] in the leave year [day] is in.
  Future<void> setLeave(int staffId, {required int? daysAYear, required int extraDays, required LocalDate day}) =>
      _api.put(
        _path('/staff/$staffId/leave'),
        body: {'days_a_year': daysAYear, 'extra_days': extraDays, 'day': day.toIso()},
      );

  /// Who one of their own shifts could be swapped with.
  Future<List<SwapColleague>> colleaguesFor(int shiftId) async {
    final response = await _api.get(_path('/shifts/$shiftId/colleagues'));
    return readResponse(
      () => [
        for (final each in (response! as Map<String, dynamic>).objects('data'))
          SwapColleague(
            id: each.field<int>('id'),
            name: each.optional<String>('name') ?? '',
            canTake: each.optional<bool>('can_take') ?? false,
            exchanges: [
              for (final shift in each.objects('exchanges')) (id: shift.field<int>('id'), shift: _swapShift(shift)),
            ],
          ),
      ],
    );
  }

  /// Asks a colleague to take their shift, or to exchange it for
  /// [backShiftId] of theirs.
  Future<void> askToSwap(int shiftId, {required int colleagueId, int? backShiftId, String? note}) => _api.post(
    _path('/shift-swaps'),
    body: {'shift_id': shiftId, 'colleague_staff_id': colleagueId, 'back_shift_id': ?backShiftId, 'note': ?_tidy(note)},
  );

  /// Offers their shift to every colleague who could take it: the first to
  /// agree gets it.
  Future<void> offerToEveryone(int shiftId, {String? note}) =>
      _api.post(_path('/shift-swaps'), body: {'shift_id': shiftId, 'for_everyone': true, 'note': ?_tidy(note)});

  /// The swaps they asked for, are asked or could take, and those agreed
  /// between the staff they manage, the newest first.
  Future<DeskPage<ShiftSwap>> swaps({int page = 1}) async =>
      deskPageFromJson(await _api.get(_path('/shift-swaps'), query: {'page': page}), _swap);

  /// Agrees, as the colleague asked, or takes one offered to everyone.
  Future<void> acceptSwap(int id) => _api.post(_path('/shift-swaps/$id/accept'));

  Future<void> declineSwap(int id) => _api.post(_path('/shift-swaps/$id/decline'));

  Future<void> withdrawSwap(int id) => _api.post(_path('/shift-swaps/$id/withdraw'));

  /// Changes the rota: each of them works the other's shift.
  Future<void> approveSwap(int id) => _api.post(_path('/shift-swaps/$id/approve'));

  /// Refuses it, with a [note] both see.
  Future<void> refuseSwap(int id, {String? note}) =>
      _api.post(_path('/shift-swaps/$id/refuse'), body: {'note': ?_tidy(note)});
}

String? _tidy(String? text) => switch (text?.trim()) {
  null || '' => null,
  final tidy => tidy,
};

LeaveRequest _leaveRequest(Map<String, dynamic> json) => LeaveRequest(
  id: json.field<int>('id'),
  staff: _colleague(json.field<Map<String, dynamic>>('staff')),
  kind: LeaveKind.of(json.optional<String>('kind')),
  startsOn: LocalDate.parse(json.field<String>('starts_on')),
  endsOn: LocalDate.parse(json.field<String>('ends_on')),
  reason: json.optional<String>('reason'),
  status: LeaveStatus.of(json.optional<String>('status')),
  answeredBy: json.optional<String>('answered_by'),
  answerNote: json.optional<String>('answer_note'),
  canAnswer: json.optional<bool>('can_answer') ?? false,
  canWithdraw: json.optional<bool>('can_withdraw') ?? false,
);

/// The figures of [json] in the leave year [year] says.
LeaveBalance _balance(Map<String, dynamic> year, Map<String, dynamic> json) => LeaveBalance(
  startsOn: LocalDate.parse(year.field<String>('starts_on')),
  endsOn: LocalDate.parse(year.field<String>('ends_on')),
  allowed: json.field<int>('allowed'),
  left: json.field<int>('left'),
  daysAYear: json.optional<int>('days_a_year'),
  extraDays: json.optional<int>('extra_days') ?? 0,
  annual: json.optional<int>('annual') ?? 0,
  sick: json.optional<int>('sick') ?? 0,
  unpaid: json.optional<int>('unpaid') ?? 0,
  other: json.optional<int>('other') ?? 0,
);

ShiftSwap _swap(Map<String, dynamic> json) => ShiftSwap(
  id: json.field<int>('id'),
  status: SwapStatus.of(json.optional<String>('status')),
  staff: _colleague(json.field<Map<String, dynamic>>('staff')),
  shift: _swapShift(json.field<Map<String, dynamic>>('shift')),
  isForEveryone: json.optional<bool>('is_for_everyone') ?? false,
  colleague: switch (json.optional<Map<String, dynamic>>('colleague')) {
    final colleague? => _colleague(colleague),
    null => null,
  },
  inReturn: switch (json.optional<Map<String, dynamic>>('in_return')) {
    final shift? => _swapShift(shift),
    null => null,
  },
  note: json.optional<String>('note'),
  answeredBy: json.optional<String>('answered_by'),
  answerNote: json.optional<String>('answer_note'),
  canAccept: json.optional<bool>('can_accept') ?? false,
  canDecline: json.optional<bool>('can_decline') ?? false,
  canWithdraw: json.optional<bool>('can_withdraw') ?? false,
  canApprove: json.optional<bool>('can_approve') ?? false,
);

Colleague _colleague(Map<String, dynamic> json) =>
    (id: json.field<int>('id'), name: json.optional<String>('name') ?? '');

SwapShift _swapShift(Map<String, dynamic> json) => (
  day: LocalDate.parse(json.field<String>('day')),
  startsAt: momentFromJson(json, 'starts_at'),
  endsAt: momentFromJson(json, 'ends_at'),
  branch: shiftBranchFromJson(json.field<Map<String, dynamic>>('branch')),
);

final requestsRepositoryProvider = Provider<RequestsRepository>(
  (ref) => RequestsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// What the signed-in staff member does with time off and swaps, as the
/// API's policies allow. A gym only finishing with shifts starts nothing
/// new; what is waiting is still answered.
typedef RequestRights = ({
  /// Everyone but owners asks for time off. A trainer's starts today at the
  /// earliest; the others may ask for days already gone.
  bool mayAsk,
  bool isTrainer,

  /// Swaps are between colleagues, and trainers keep their own hours.
  bool maySwap,
  bool seesSwaps,

  /// Owners and managers answer, and see and set everyone's days of leave.
  bool answers,
  bool maySetLeave,
  bool isOwner,
});

final requestRightsProvider = Provider<RequestRights>((ref) {
  final role = ref.watch(deskSessionProvider.select((session) => session is DeskSignedIn ? session.gym?.role : null));
  final starts = ref.watch(deskPackageProvider.select((package) => package.starts(DeskFeature.shifts)));
  final isOwner = role == 'owner';
  final isTrainer = role == 'trainer';
  final answers = isOwner || role == 'manager';
  return (
    mayAsk: starts && role != null && !isOwner,
    isTrainer: isTrainer,
    maySwap: starts && role != null && !isOwner && !isTrainer,
    seesSwaps: role != null && !isTrainer,
    answers: answers,
    maySetLeave: answers && starts,
    isOwner: isOwner,
  );
});

final class TimeOffPages extends PagedNotifier<LeaveRequest> {
  @override
  Future<DeskPage<LeaveRequest>> fetch(int page) => ref.read(requestsRepositoryProvider).timeOff(page: page);
}

final timeOffRequestsProvider = NotifierProvider.autoDispose<TimeOffPages, PagedList<LeaveRequest>>(TimeOffPages.new);

final timeOffRequestProvider = FutureProvider.autoDispose.family<LeaveRequestDetail, int>(
  (ref, id) => ref.read(requestsRepositoryProvider).oneTimeOff(id),
);

final class SwapPages extends PagedNotifier<ShiftSwap> {
  @override
  Future<DeskPage<ShiftSwap>> fetch(int page) => ref.read(requestsRepositoryProvider).swaps(page: page);
}

final shiftSwapsProvider = NotifierProvider.autoDispose<SwapPages, PagedList<ShiftSwap>>(SwapPages.new);

/// By a day in the leave year; null is today.
final myLeaveProvider = FutureProvider.autoDispose.family<LeaveBalance, LocalDate?>(
  (ref, day) => ref.read(requestsRepositoryProvider).myLeave(day: day),
);

final everyonesLeaveProvider = FutureProvider.autoDispose.family<LeaveYear, LocalDate?>(
  (ref, day) => ref.read(requestsRepositoryProvider).everyonesLeave(day: day),
);

/// By the id of one of their own shifts.
final swapColleaguesProvider = FutureProvider.autoDispose.family<List<SwapColleague>, int>(
  (ref, shiftId) => ref.read(requestsRepositoryProvider).colleaguesFor(shiftId),
);

/// Loads again everything that asking for time off or a swap, or answering
/// one, changes: the rota and a trainer's sessions too.
void reloadRequests(void Function(ProviderOrFamily provider) invalidate) {
  [
    timeOffRequestsProvider,
    timeOffRequestProvider,
    shiftSwapsProvider,
    myLeaveProvider,
    everyonesLeaveProvider,
    swapColleaguesProvider,
    trainerTimeOffProvider,
    deskFreeTimesProvider,
  ].forEach(invalidate);
  reloadShifts(invalidate);
  reloadTraining(invalidate);
}
