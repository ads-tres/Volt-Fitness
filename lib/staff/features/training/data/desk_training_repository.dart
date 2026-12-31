import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/fees/missed_fees.dart';
import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../../core/sale_price.dart';
import '../domain/desk_training.dart';

/// A package from the staff API (`GET training-packages`).
DeskTrainingPackage deskTrainingPackageFromJson(Map<String, dynamic> json) => DeskTrainingPackage(
  id: json.field<int>('id'),
  name: json.field<String>('name'),
  sessionsCount: json.field<int>('sessions_count'),
  validDays: json.field<int>('valid_days'),
  price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
  pricePerSession: switch (json.optional<Map<String, dynamic>>('price_per_session')) {
    final money? => Money.fromJson(money),
    null => null,
  },
);

/// A member's training, as the staff API's `TrainingPackResource` describes
/// it. Trainers get it without its money.
DeskTraining deskTrainingFromJson(Map<String, dynamic> json) {
  final member = json.field<Map<String, dynamic>>('member');
  final trainer = json.field<Map<String, dynamic>>('trainer');
  final sessions = json.field<Map<String, dynamic>>('sessions');
  final price = json.optional<Map<String, dynamic>>('price');
  return DeskTraining(
    id: json.field<int>('id'),
    memberId: member.field<int>('id'),
    memberName: member.optional<String>('full_name') ?? '',
    memberPhone: member.optional<String>('phone') ?? '',
    name: json.field<Map<String, dynamic>>('package').field<String>('name'),
    trainerId: trainer.field<int>('id'),
    trainerName: trainer.optional<String>('name') ?? '',
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
    status: DeskTrainingStatus.values.firstWhere(
      (status) => status.api == json.optional<String>('status'),
      orElse: () => DeskTrainingStatus.unknown,
    ),
    startsOn: LocalDate.parse(json.field<String>('starts_on')),
    endsOn: LocalDate.parse(json.field<String>('ends_on')),
    sessionsCount: sessions.field<int>('count'),
    sessionsUsed: sessions.field<int>('used'),
    sessionsBooked: sessions.field<int>('booked'),
    sessionsLeftToBook: sessions.field<int>('left_to_book'),
    money: price == null
        ? null
        : (
            price: Money.fromJson(price),
            paid: Money.fromJson(json.field<Map<String, dynamic>>('amount_paid')),
            due: Money.fromJson(json.field<Map<String, dynamic>>('balance_due')),
            discountReason: json.optional<String>('discount_reason'),
          ),
    parts: agreedPartsFromJson(json),
    cancelReason: json.optional<Map<String, dynamic>>('cancelled')?.optional<String>('reason'),
  );
}

/// One session, as the staff API's `TrainingSessionResource` describes it.
DeskTrainingSession deskTrainingSessionFromJson(Map<String, dynamic> json) {
  final member = json.field<Map<String, dynamic>>('member');
  final note = json.optional<String>('note')?.trim() ?? '';
  return DeskTrainingSession(
    id: json.field<int>('id'),
    trainingId: json.field<int>('training_pack_id'),
    packageName: json.optional<Map<String, dynamic>>('package')?.optional<String>('name') ?? '',
    memberId: member.field<int>('id'),
    memberName: member.optional<String>('full_name') ?? '',
    memberPhone: member.optional<String>('phone') ?? '',
    trainerName: json.optional<Map<String, dynamic>>('trainer')?.optional<String>('name') ?? '',
    startsAt: GymTime.parse(json.field<String>('starts_at')),
    minutes: json.field<int>('minutes'),
    status: DeskSessionStatus.values.firstWhere(
      (status) => status.api == json.optional<String>('status'),
      orElse: () => DeskSessionStatus.unknown,
    ),
    note: note.isEmpty ? null : note,
    cancelFeeNow: feeFromJson(json, 'cancel_fee_now'),
  );
}

/// Personal training at the desk (the gym platform's ADR 0052): the packages
/// on sale, members' training, and its sessions. Staff see the training sold
/// at their branches, a trainer only their own. Payments go through the
/// payment sheet. Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s.
final class DeskTrainingRepository {
  const DeskTrainingRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  int get _branchId => switch (_session()) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };

  /// The packages sold at the desk's branch, cheapest first.
  Future<List<DeskTrainingPackage>> onSale() async {
    final response = await _api.get(_path('/training-packages'), query: {'branch_id': _branchId});
    return readResponse(
      () => [
        for (final package in (response! as Map<String, dynamic>).objects('data')) deskTrainingPackageFromJson(package),
      ],
    );
  }

  /// All of the member's training, newest first.
  Future<List<DeskTraining>> of(int memberId) => _packs({'member_id': memberId});

  /// Everyone's training running now or still to start, newest first.
  Future<List<DeskTraining>> current() async {
    final [active, upcoming] = await Future.wait([
      _packs({'status': DeskTrainingStatus.active.api}),
      _packs({'status': DeskTrainingStatus.upcoming.api}),
    ]);
    return [...upcoming, ...active];
  }

  Future<List<DeskTraining>> _packs(Map<String, Object> query) async {
    final response = await _api.get(_path('/training-packs'), query: query);
    return readResponse(
      () => [for (final pack in (response! as Map<String, dynamic>).objects('data')) deskTrainingFromJson(pack)],
    );
  }

  Future<DeskTraining> read(int trainingId) async => _read(await _api.get(_path('/training-packs/$trainingId')));

  /// Sells the member a package with a trainer at the desk's branch, from
  /// [startsOn] or else today.
  Future<DeskTraining> sell(
    int memberId,
    int packageId, {
    required int trainerId,
    LocalDate? startsOn,
    String? promoCode,
    String? discount,
    String? discountReason,
  }) async => _read(
    await _api.post(
      _path('/training-packs'),
      body: {
        'member_id': memberId,
        'training_package_id': packageId,
        'trainer_staff_id': trainerId,
        'branch_id': _branchId,
        'starts_on': ?startsOn?.toIso(),
        ...salePriceToApi(promoCode: promoCode, discount: discount, discountReason: discountReason),
      },
    ),
  );

  /// Cancels training, for owners and managers. Sessions booked on it stay.
  Future<DeskTraining> cancel(int trainingId, {required String reason}) async =>
      _read(await _api.post(_path('/training-packs/$trainingId/cancel'), body: {'reason': reason.trim()}));

  DeskTraining _read(Object? response) {
    final data = dataObject(response);
    return readResponse(() => deskTrainingFromJson(data));
  }

  /// Sessions by start time, on days from [from] to [to].
  Future<List<DeskTrainingSession>> sessions({
    LocalDate? from,
    LocalDate? to,
    int? memberId,
    int? trainerId,
    DeskSessionStatus? status,
  }) async {
    final sessions = <DeskTrainingSession>[];
    for (var page = 1, more = true; more; page++) {
      final response = await _api.get(
        _path('/training-sessions'),
        query: {
          'from': ?from?.toIso(),
          'to': ?to?.toIso(),
          'member_id': ?memberId,
          'trainer_id': ?trainerId,
          'status': ?status?.api,
          'page': page,
        },
      );
      final read = deskPageFromJson(response, deskTrainingSessionFromJson);
      sessions.addAll(read.items);
      more = read.hasMore;
    }
    return sessions;
  }

  /// When the trainer is free that day for a session of [minutes].
  Future<List<GymTime>> freeTimes(int trainingId, {required LocalDate day, required int minutes}) async {
    final response = await _api.get(
      _path('/training-packs/$trainingId/free-times'),
      query: {'date': day.toIso(), 'minutes': minutes},
    );
    return readResponse(
      () => [
        for (final time in (response! as Map<String, dynamic>).field<List<dynamic>>('data'))
          GymTime.parse(time as String),
      ],
    );
  }

  /// Books a session straight away. The member is told.
  Future<DeskTrainingSession> book(int trainingId, {required GymTime at, required int minutes, String? note}) async {
    final written = note?.trim() ?? '';
    return _readSession(
      await _api.post(
        _path('/training-packs/$trainingId/sessions'),
        body: {'starts_at': at.iso, 'minutes': minutes, if (written.isNotEmpty) 'note': written},
      ),
    );
  }

  /// Marks a session done or missed, once it has started. Neither can be
  /// taken back.
  Future<DeskTrainingSession> mark(int sessionId, {required bool done}) =>
      _change(sessionId, done ? 'done' : 'no-show');

  /// Answers a session the member asked for in the app. They are told.
  Future<DeskTrainingSession> answer(int sessionId, {required bool confirm}) =>
      _change(sessionId, confirm ? 'confirm' : 'decline');

  /// The session as it is by now, or null when it is gone from the list.
  Future<DeskTrainingSession?> readAgain(DeskTrainingSession session) async {
    final day = session.startsAt.date;
    final sameDay = await sessions(from: day, to: day, memberId: session.memberId);
    return sameDay.where((each) => each.id == session.id).firstOrNull;
  }

  /// Cancels a session and gives it back to the training. The member is
  /// told. Too late to be free, they pay the fee only when [chargeFee].
  Future<DeskTrainingSession> cancelSession(int sessionId, {required bool chargeFee}) =>
      _change(sessionId, 'cancel', body: {'charge_fee': chargeFee});

  Future<DeskTrainingSession> _change(int sessionId, String action, {Map<String, Object?>? body}) async =>
      _readSession(await _api.post(_path('/training-sessions/$sessionId/$action'), body: body));

  DeskTrainingSession _readSession(Object? response) {
    final data = dataObject(response);
    return readResponse(() => deskTrainingSessionFromJson(data));
  }
}

final deskTrainingRepositoryProvider = Provider<DeskTrainingRepository>(
  (ref) => DeskTrainingRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// The packages on sale at the desk's branch.
final deskTrainingPackagesProvider = FutureProvider.autoDispose<List<DeskTrainingPackage>>(
  (ref) => ref.read(deskTrainingRepositoryProvider).onSale(),
);

/// One member's training.
final memberTrainingProvider = FutureProvider.autoDispose.family<List<DeskTraining>, int>(
  (ref, memberId) => ref.read(deskTrainingRepositoryProvider).of(memberId),
);

/// Everyone's training running now or still to start.
final currentTrainingProvider = FutureProvider.autoDispose<List<DeskTraining>>(
  (ref) => ref.read(deskTrainingRepositoryProvider).current(),
);

/// One training with its sessions, the latest first.
typedef TrainingWithSessions = ({DeskTraining training, List<DeskTrainingSession> sessions});

final deskTrainingProvider = FutureProvider.autoDispose.family<TrainingWithSessions, int>((ref, trainingId) async {
  final repository = ref.read(deskTrainingRepositoryProvider);
  final training = await repository.read(trainingId);
  // The API lists sessions by member and trainer, not by training.
  final sessions = await repository.sessions(
    from: training.startsOn,
    to: training.endsOn,
    memberId: training.memberId,
    trainerId: training.trainerId,
  );
  return (
    training: training,
    sessions: [
      for (final session in sessions.reversed)
        if (session.trainingId == trainingId) session,
    ],
  );
});

/// One day's sessions by start time, but not those given up.
final daySessionsProvider = FutureProvider.autoDispose.family<List<DeskTrainingSession>, LocalDate>((ref, day) async {
  final sessions = await ref.read(deskTrainingRepositoryProvider).sessions(from: day, to: day);
  return [
    for (final session in sessions)
      if (session.status != DeskSessionStatus.cancelled && session.status != DeskSessionStatus.declined) session,
  ];
});

/// What waits for the desk or the trainer: sessions members asked for in the
/// app, and those of the last [_daysToMark] days nobody marked.
typedef WaitingSessions = ({List<DeskTrainingSession> asked, List<DeskTrainingSession> toMark});

const _daysToMark = 14;

final waitingSessionsProvider = FutureProvider.autoDispose<WaitingSessions>((ref) async {
  final today = ref.watch(todayProvider);
  final repository = ref.read(deskTrainingRepositoryProvider);
  final [asked, toMark] = await Future.wait([
    repository.sessions(from: today, status: DeskSessionStatus.requested),
    repository.sessions(from: today.addDays(-_daysToMark), to: today.addDays(-1), status: DeskSessionStatus.booked),
  ]);
  return (asked: asked, toMark: toMark);
});

/// The trainer's free start times for a training, day and session length.
final deskFreeTimesProvider = FutureProvider.autoDispose.family<List<GymTime>, (int, LocalDate, int)>(
  (ref, key) => ref.read(deskTrainingRepositoryProvider).freeTimes(key.$1, day: key.$2, minutes: key.$3),
);

/// Loads everything about training again with a ref's or container's
/// [invalidate], after a change to any of it.
void reloadTraining(void Function(ProviderOrFamily provider) invalidate) => [
  memberTrainingProvider,
  currentTrainingProvider,
  deskTrainingProvider,
  daySessionsProvider,
  waitingSessionsProvider,
].forEach(invalidate);
