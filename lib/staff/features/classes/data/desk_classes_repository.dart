import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/fees/missed_fees.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../domain/desk_class.dart';

/// A class from the staff API (`GET group-classes` and `group-classes/{id}`).
DeskClass deskClassFromJson(Map<String, dynamic> json) {
  final type = json.field<Map<String, dynamic>>('class_type');
  final cancelled = json.optional<Map<String, dynamic>>('cancelled');
  String? named(String? name) => name == null || name.trim().isEmpty ? null : name.trim();
  return DeskClass(
    id: json.field<int>('id'),
    typeId: type.field<int>('id'),
    name: type.field<String>('name'),
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name') ?? '',
    branchId: json.optional<Map<String, dynamic>>('branch')?.optional<int>('id'),
    trainerName: named(json.optional<Map<String, dynamic>>('trainer')?.optional<String>('name')),
    startsAt: GymTime.parse(json.field<String>('starts_at')),
    minutes: json.field<int>('minutes'),
    capacity: json.field<int>('capacity'),
    booked: json.optional<int>('booked') ?? 0,
    waiting: json.optional<int>('waiting') ?? 0,
    room: named(json.optional<String>('room')),
    cancelled: cancelled != null,
    cancelReason: named(cancelled?.optional<String>('reason')),
    places: [for (final booking in json.objects('bookings')) deskPlaceFromJson(booking)],
  );
}

DeskPlace deskPlaceFromJson(Map<String, dynamic> json) {
  final member = json.field<Map<String, dynamic>>('member');
  return DeskPlace(
    id: json.field<int>('id'),
    memberId: member.field<int>('id'),
    memberName: member.optional<String>('full_name') ?? '',
    memberPhone: member.optional<String>('phone') ?? '',
    status: DeskPlaceStatus.values.firstWhere(
      (status) => status.api == json.optional<String>('status'),
      orElse: () => DeskPlaceStatus.unknown,
    ),
    inTheApp: json.optional<bool>('in_the_app') ?? false,
    cancelFeeNow: feeFromJson(json, 'cancel_fee_now'),
  );
}

/// Group classes at the desk (the gym platform's ADR 0055): a day's classes
/// at the desk's branch, booking members, and who came. Whatever changes a
/// class answers with it and its members. Every call throws a [Failure]; the
/// API's refusals are [ValidationFailure]s.
final class DeskClassesRepository {
  const DeskClassesRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// The classes of [day] at the desk's branch by start time, cancelled ones
  /// too. A trainer gets only those they teach.
  Future<List<DeskClass>> onDay(LocalDate day) async {
    final branchId = switch (_session()) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => null,
    };
    final classes = <DeskClass>[];
    for (var page = 1, last = 1; page <= last; page++) {
      final response = await _api.get(
        _path('/group-classes'),
        query: {'from': day.toIso(), 'to': day.toIso(), 'branch_id': ?branchId, 'page': page},
      );
      readResponse(() {
        final json = response! as Map<String, dynamic>;
        classes.addAll(json.objects('data').map(deskClassFromJson));
        last = json.optional<Map<String, dynamic>>('meta')?.optional<int>('last_page') ?? 1;
      });
    }
    return classes;
  }

  /// One class with its members.
  Future<DeskClass> read(int classId) async => _read(await _api.get(_path('/group-classes/$classId')));

  /// Books the member, or puts them on the waiting list when it is full.
  Future<DeskClass> book(int classId, int memberId) async =>
      _read(await _api.post(_path('/group-classes/$classId/bookings'), body: {'member_id': memberId}));

  /// Gives up a place, or takes a member off the waiting list, before the
  /// class starts. The first member waiting who can gets the place. Too late
  /// to be free, the member pays the fee only when [chargeFee].
  Future<DeskClass> giveUp(int placeId, {required bool chargeFee}) async =>
      _read(await _api.post(_path('/class-bookings/$placeId/cancel'), body: {'charge_fee': chargeFee}));

  /// Marks whether the member came, once the class has started.
  Future<DeskClass> mark(int placeId, {required bool came}) async => _read(
    await _api.post(
      _path('/class-bookings/$placeId/mark'),
      body: {'status': (came ? DeskPlaceStatus.attended : DeskPlaceStatus.noShow).api},
    ),
  );

  /// Marks everyone booked and not marked yet a no-show.
  Future<DeskClass> markRestNoShow(int classId) async =>
      _read(await _api.post(_path('/group-classes/$classId/mark-rest-no-show')));

  /// Cancels a class that hasn't started, for owners and managers. Its
  /// members are told.
  Future<DeskClass> cancel(int classId, {required String reason}) async =>
      _read(await _api.post(_path('/group-classes/$classId/cancel'), body: {'reason': reason.trim()}));

  DeskClass _read(Object? response) {
    final data = dataObject(response);
    return readResponse(() => deskClassFromJson(data));
  }
}

final deskClassesRepositoryProvider = Provider<DeskClassesRepository>(
  (ref) => DeskClassesRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// A day's classes at the desk's branch.
final deskClassesProvider = FutureProvider.autoDispose.family<List<DeskClass>, LocalDate>(
  (ref, day) => ref.read(deskClassesRepositoryProvider).onDay(day),
);

/// One class with its members, kept as the API last answered. The changes
/// throw a [Failure] and leave it as it was.
final class DeskClassNotifier extends AsyncNotifier<DeskClass> {
  DeskClassNotifier(this.classId);

  final int classId;

  @override
  Future<DeskClass> build() => ref.read(deskClassesRepositoryProvider).read(classId);

  Future<DeskClass> book(int memberId) => _change((classes) => classes.book(classId, memberId));

  /// Loads it again and keeps what is shown when that fails.
  Future<DeskClass> reload() => _change((classes) => classes.read(classId));

  Future<DeskClass> giveUp(int placeId, {required bool chargeFee}) =>
      _change((classes) => classes.giveUp(placeId, chargeFee: chargeFee));

  Future<DeskClass> mark(int placeId, {required bool came}) => _change((classes) => classes.mark(placeId, came: came));

  Future<DeskClass> markRestNoShow() => _change((classes) => classes.markRestNoShow(classId));

  Future<DeskClass> cancel(String reason) => _change((classes) => classes.cancel(classId, reason: reason));

  Future<DeskClass> _change(Future<DeskClass> Function(DeskClassesRepository classes) call) async {
    final changed = await call(ref.read(deskClassesRepositoryProvider));
    if (ref.mounted) {
      state = AsyncData(changed);
      // The day's list counts places too.
      ref.invalidate(deskClassesProvider);
    }
    return changed;
  }
}

final deskClassProvider = AsyncNotifierProvider.autoDispose.family<DeskClassNotifier, DeskClass, int>(
  DeskClassNotifier.new,
);
