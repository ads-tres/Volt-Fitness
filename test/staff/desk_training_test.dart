import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/training/data/desk_training_repository.dart';
import 'package:gym_mobile/staff/features/training/data/trainers_repository.dart';
import 'package:gym_mobile/staff/features/training/domain/desk_training.dart';

import '../support/test_doubles.dart';

/// Personal training at the desk, as the staff API describes it (the gym
/// platform's ADR 0052 and 0054).
void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

  Map<String, Object?> packOf({int id = 601, Map<String, Object?> extra = const {}}) => {
    'id': id,
    'member': {'id': 4, 'full_name': 'Meron Bekele', 'phone': '+251944567890'},
    'package': {'id': 1, 'name': '10 sessions'},
    'trainer': {'id': 4, 'name': 'Dawit Tesfaye'},
    'branch': {'id': 1, 'code': 'MAIN', 'name': 'Main Branch'},
    'status': 'active',
    'starts_on': '2026-09-24',
    'ends_on': '2026-11-22',
    'sessions': {'count': 10, 'used': 2, 'booked': 1, 'left_to_book': 7},
    'price': money(450000),
    'list_price': money(500000),
    'discount_reason': 'Promo code VOLT10',
    'amount_paid': money(300000),
    'balance_due': money(150000),
    'cancelled': null,
    ...extra,
  };

  Map<String, Object?> sessionOf(int id, {Map<String, Object?> extra = const {}}) => {
    'id': id,
    'training_pack_id': 601,
    'package': {'id': 1, 'name': '10 sessions'},
    'member': {'id': 4, 'full_name': 'Meron Bekele', 'phone': '+251944567890'},
    'trainer': {'id': 4, 'name': 'Dawit Tesfaye'},
    'starts_at': '2026-10-14T18:00:00+03:00',
    'minutes': 60,
    'status': 'booked',
    'asked_for_in_the_app': false,
    'note': null,
    'can_mark': false,
    'can_answer': false,
    'earned': null,
    ...extra,
  };

  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    String phone = FakeFrontDesk.staffPhone,
    String role = 'owner',
    Map<String, String> features = const {},
  }) async {
    final container = ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = features,
      ),
    );
    if (adapter != null) container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: adapter == null ? 'fake-desk-token:$phone' : '9|desk',
      name: 'Demo',
      gyms: [DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: role, worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field], field, [message]));

  test('reads training with its money, and without it for a trainer', () {
    final training = deskTrainingFromJson(packOf());
    expect((training.name, training.trainerId, training.memberName), ('10 sessions', 4, 'Meron Bekele'));
    expect((training.sessionsUsed, training.sessionsBooked, training.sessionsLeftToBook), (2, 1, 7));
    expect(training.money!.due, const Money(150000, 'ETB'));
    expect(training.money!.discountReason, 'Promo code VOLT10');
    expect((training.owes, training.canBook), (true, true));

    final forTrainer = deskTrainingFromJson(
      packOf(extra: {'price': null, 'list_price': null, 'discount_reason': null, 'amount_paid': null, 'balance_due': null}),
    );
    expect((forTrainer.money, forTrainer.owes, forTrainer.canBook), (null, false, true));

    final cancelled = deskTrainingFromJson(
      packOf(
        extra: {
          'status': 'cancelled',
          'cancelled': {'at': '2026-10-13T00:00:00Z', 'reason': 'Moved away'},
        },
      ),
    );
    expect((cancelled.cancelReason, cancelled.canBook), ('Moved away', false));
    expect(deskTrainingFromJson(packOf(extra: {'status': 'paused'})).status, DeskTrainingStatus.unknown);
  });

  test('a session is marked once it has started, and answered only before', () {
    // 18:00 in Addis Ababa, wherever the phone thinks it is.
    final before = DateTime.utc(2026, 10, 14, 14, 59);
    final after = DateTime.utc(2026, 10, 14, 15);
    final booked = deskTrainingSessionFromJson(sessionOf(1, extra: {'note': ' '}));
    expect((booked.startsAt.date, booked.startsAt.hour, booked.note), (LocalDate(2026, 10, 14), 18, null));
    expect((booked.canMark(before), booked.canMark(after)), (false, true));
    expect((booked.canAnswer(before), booked.canCancel), (false, true));

    final asked = deskTrainingSessionFromJson(sessionOf(1, extra: {'status': 'requested'}));
    expect((asked.canAnswer(before), asked.canAnswer(after)), (true, false));
    expect((asked.canMark(after), asked.canCancel), (false, true));

    final done = deskTrainingSessionFromJson(sessionOf(1, extra: {'status': 'done'}));
    expect((done.canMark(after), done.canCancel), (false, false), reason: 'a mark is final');
  });

  test('a day\'s sessions come from every page, without those given up', () async {
    final adapter = StubAdapter((request) {
      final page = request.queryParameters['page'] as int;
      return jsonResponse(200, {
        'data': [
          sessionOf(page * 10),
          sessionOf(page * 10 + 1, extra: {'status': page == 1 ? 'cancelled' : 'declined'}),
        ],
        'links': {'next': page == 1 ? 'https://…?page=2' : null},
      });
    });
    final container = await desk(adapter: adapter);
    final sessions = await container.read(daySessionsProvider(LocalDate(2026, 10, 14)).future);
    expect(sessions.map((session) => session.id), [10, 20]);
    expect(adapter.requests.map((request) => request.path).toSet(), {'/organizations/demo-gym/training-sessions'});
    expect(adapter.requests.last.queryParameters, {'from': '2026-10-14', 'to': '2026-10-14', 'page': 2});
  });

  test('one training is shown with its own sessions, the latest first', () async {
    final adapter = StubAdapter(
      (request) => request.path.endsWith('/training-packs/601')
          ? jsonResponse(200, {'data': packOf()})
          : jsonResponse(200, {
              'data': [
                sessionOf(1),
                sessionOf(2, extra: {'training_pack_id': 588}),
                sessionOf(3),
              ],
              'links': {'next': null},
            }),
    );
    final container = await desk(adapter: adapter);
    final loaded = await container.read(deskTrainingProvider(601).future);
    expect(loaded.sessions.map((session) => session.id), [3, 1]);
    expect(adapter.requests.last.queryParameters, {
      'from': '2026-09-24',
      'to': '2026-11-22',
      'member_id': 4,
      'trainer_id': 4,
      'page': 1,
    });
  });

  test('sells, books, marks and answers with what the API asks for', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': request.path.contains('/training-sessions/') || request.path.endsWith('/sessions')
            ? sessionOf(9)
            : packOf(),
      }),
    );
    final training = (await desk(adapter: adapter)).read(deskTrainingRepositoryProvider);

    await training.sell(4, 1, trainerId: 5, startsOn: LocalDate(2026, 10, 20), promoCode: ' VOLT10 ');
    expect(adapter.requests.last.path, '/organizations/demo-gym/training-packs');
    expect(adapter.requests.last.data, {
      'member_id': 4,
      'training_package_id': 1,
      'trainer_staff_id': 5,
      'branch_id': 1,
      'starts_on': '2026-10-20',
      'promo_code': 'VOLT10',
    });
    await training.sell(4, 1, trainerId: 5);
    expect((adapter.requests.last.data as Map).keys, isNot(contains('starts_on')), reason: 'from today');

    final at = GymTime.parse('2026-10-16T17:00:00+03:00');
    await training.book(601, at: at, minutes: 45, note: ' Legs ');
    expect(adapter.requests.last.path, '/organizations/demo-gym/training-packs/601/sessions');
    expect(adapter.requests.last.data, {'starts_at': '2026-10-16T17:00:00+03:00', 'minutes': 45, 'note': 'Legs'});

    await training.mark(9, done: true);
    await training.mark(9, done: false);
    await training.answer(9, confirm: true);
    await training.answer(9, confirm: false);
    await training.cancelSession(9, chargeFee: true);
    expect(adapter.requests.last.data, {'charge_fee': true});
    expect(adapter.requests.reversed.take(5).toList().reversed.map((request) => request.path.split('/').last), [
      'done',
      'no-show',
      'confirm',
      'decline',
      'cancel',
    ]);
  });

  test('owners get trainers from the staff list, those at the desk\'s branch only', () async {
    Map<String, Object?> staff(int id, String name, String role, {List<int>? branches}) => {
      'id': id,
      'name': name,
      'role': role,
      'works_at_all_branches': branches == null,
      'branches': [
        for (final branch in branches ?? const <int>[]) {'id': branch, 'code': 'B$branch', 'name': 'Branch $branch'},
      ],
    };
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': request.queryParameters['page'] == 1
            ? [staff(1, 'Owner', 'owner'), staff(8, 'Sara', 'trainer'), staff(9, 'Biniam', 'trainer', branches: [2])]
            : [staff(12, 'Dawit', 'trainer', branches: [1, 2])],
        'links': {'next': request.queryParameters['page'] == 1 ? '…' : null},
      }),
    );
    final trainers = await (await desk(adapter: adapter)).read(deskTrainersProvider.future);
    expect(trainers.map((trainer) => trainer.name), ['Dawit', 'Sara']);
    expect(trainers.first.branches!.map((branch) => branch.id), [1, 2]);
    expect(trainers.last.branches, isNull, reason: 'at every branch');
  });

  test('receptionists, who can\'t list the staff, get the trainers with work at the branch', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': request.path.endsWith('/training-packs')
            ? [
                packOf(),
                packOf(
                  id: 602,
                  extra: {
                    'trainer': {'id': 9, 'name': 'Biniam'},
                    'branch': {'id': 2, 'code': 'BOLE', 'name': 'Bole Branch'},
                  },
                ),
              ]
            : [
                {
                  'branch': {'id': 1, 'name': 'Main Branch'},
                  'trainer': request.queryParameters['page'] == 1 ? null : {'id': 5, 'name': 'Abel Kassa'},
                },
              ],
        if (request.path.endsWith('/group-classes'))
          'links': {'next': request.queryParameters['page'] == 1 ? '…' : null},
      }),
    );
    final container = await desk(adapter: adapter, role: 'receptionist');
    final trainers = await container.read(deskTrainersProvider.future);
    expect(trainers.map((trainer) => trainer.id), [5, 4]);
    final classes = adapter.requests.last.queryParameters;
    expect(classes['branch_id'], 1);
    expect(LocalDate.parse('${classes['from']}').daysUntil(LocalDate.parse('${classes['to']}')), 6);
    expect(adapter.requests.any((request) => request.path.endsWith('/staff')), isFalse);
  });

  test('a week and time off go to the API as it writes them', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': request.path.endsWith('/hours')
            ? [
                {'weekday': 1, 'branch_id': 1, 'starts_at': '07:00', 'ends_at': '10:00'},
              ]
            : {'id': 7, 'trainer_staff_id': 4, 'starts_on': '2026-10-15', 'ends_on': '2026-10-16', 'cancelled_sessions': 2},
      }),
    );
    final trainers = (await desk(adapter: adapter)).read(trainersRepositoryProvider);
    const window = (weekday: 1, branchId: 1, startsAt: '07:00', endsAt: '10:00');
    expect(await trainers.setWeek(4, [window]), [window]);
    expect(adapter.requests.last.method, 'PUT');
    expect(adapter.requests.last.path, '/organizations/demo-gym/trainers/4/hours');
    expect(adapter.requests.last.data, {
      'hours': [
        {'weekday': 1, 'branch_id': 1, 'starts_at': '07:00', 'ends_at': '10:00'},
      ],
    });

    final cancelled = await trainers.addTimeOff(4, startsOn: LocalDate(2026, 10, 15), endsOn: LocalDate(2026, 10, 16), reason: ' ');
    expect(cancelled, 2);
    expect(adapter.requests.last.data, {'trainer_staff_id': 4, 'starts_on': '2026-10-15', 'ends_on': '2026-10-16'});
  });

  group('the fake', () {
    test('shows a trainer their own training without its money, and accountants everything', () async {
      final trainer = (await desk(phone: FakeFrontDesk.trainerPhone, role: 'trainer')).read(deskTrainingRepositoryProvider);
      final own = await trainer.current();
      expect(own.map((training) => (training.id, training.money)), [(601, null)]);
      expect(trainer.read(602), throwsA(isA<ForbiddenFailure>()));

      final accountant = (await desk(phone: FakeFrontDesk.accountantPhone)).read(deskTrainingRepositoryProvider);
      expect((await accountant.current()).map((training) => training.id), [602, 601]);
      expect(accountant.mark(804, done: true), throwsA(isA<ForbiddenFailure>()));
    });

    test('offers only times the trainer works and is free, and refuses the rest', () async {
      final training = (await desk()).read(deskTrainingRepositoryProvider);
      // Dawit works 15:00 to 19:00 that Thursday, with Meron at 16:00 and
      // Spinning at 18:00; the morning is free.
      final times = await training.freeTimes(601, day: LocalDate(2026, 10, 15), minutes: 60);
      expect(times.map((time) => time.iso.substring(11, 16)), [
        '07:00', '07:30', '08:00', '08:30', '09:00', '09:30', '10:00', '15:00', '17:00', //
      ]);
      expect(await training.freeTimes(601, day: LocalDate(2026, 10, 18), minutes: 60), isEmpty, reason: 'a Sunday');

      GymTime at(String time) => GymTime.parse(times.first.iso.replaceFirst('07:00', time));
      await expectLater(
        training.book(601, at: at('16:30'), minutes: 30),
        refused('starts_at', 'The trainer already has a session then.'),
      );
      await expectLater(
        training.book(601, at: at('17:30'), minutes: 60),
        refused('starts_at', 'The trainer is teaching a class then.'),
      );
      await expectLater(
        training.book(601, at: at('12:00'), minutes: 60),
        refused('starts_at', "The trainer doesn't work at this branch then. Choose one of the free times."),
      );

      final session = await training.book(601, at: times.first, minutes: 60);
      expect(session.status, DeskSessionStatus.booked);
      expect((await training.read(601)).sessionsLeftToBook, 3);
    });

    test('marks are final, and only for sessions that have started', () async {
      final training = (await desk()).read(deskTrainingRepositoryProvider);
      expect((await training.mark(804, done: true)).status, DeskSessionStatus.done);
      await expectLater(training.mark(804, done: false), refused('training_session', "This session isn't booked."));
      await expectLater(
        training.mark(805, done: true),
        refused('training_session', 'A session can be marked once it has started.'),
      );
      await expectLater(
        training.answer(805, confirm: true),
        refused('training_session', "This session isn't waiting for an answer."),
      );
    });

    test('only owners cancel training, and nothing is owed on it then', () async {
      final receptionist = (await desk(phone: FakeFrontDesk.twoGymsPhone)).read(deskTrainingRepositoryProvider);
      await expectLater(receptionist.cancel(601, reason: 'Moved'), throwsA(isA<ForbiddenFailure>()));

      final owner = (await desk()).read(deskTrainingRepositoryProvider);
      final cancelled = await owner.cancel(601, reason: 'Moved');
      expect((cancelled.status, cancelled.owes, cancelled.canBook), (DeskTrainingStatus.cancelled, false, false));
      await expectLater(
        owner.cancel(601, reason: 'Again'),
        refused('training_pack', 'This training is already cancelled.'),
      );
    });

    test('time off cancels the sessions on its days, and a trainer adds only their own', () async {
      final container = await desk(
        phone: FakeFrontDesk.trainerPhone,
        role: 'trainer',
        // Where the gym plans shifts, they ask for it instead.
        features: {'shifts': 'not_included'},
      );
      final trainers = container.read(trainersRepositoryProvider);
      expect((await container.read(deskTrainersProvider.future)).map((trainer) => trainer.name), ['Dawit Tesfaye']);
      await expectLater(
        trainers.addTimeOff(5, startsOn: LocalDate(2026, 10, 15), endsOn: LocalDate(2026, 10, 15)),
        throwsA(isA<ForbiddenFailure>()),
      );
      await expectLater(
        trainers.addTimeOff(4, startsOn: LocalDate(2026, 10, 13), endsOn: LocalDate(2026, 10, 15)),
        refused('starts_on', 'Time off can start today at the earliest.'),
      );
      expect(await trainers.addTimeOff(4, startsOn: LocalDate(2026, 10, 15), endsOn: LocalDate(2026, 10, 16)), 2);
      final training = container.read(deskTrainingRepositoryProvider);
      expect(await training.freeTimes(601, day: LocalDate(2026, 10, 15), minutes: 30), isEmpty);
      expect((await training.read(601)).sessionsLeftToBook, 6);

      final added = (await trainers.timeOff(4)).first;
      await trainers.removeTimeOff(added.id);
      expect((await trainers.timeOff(4)).map((off) => off.reason), ['Family visit']);
    });

    test('hours that overlap or end before they start are refused', () async {
      final trainers = (await desk()).read(trainersRepositoryProvider);
      await expectLater(
        trainers.setWeek(4, const [
          (weekday: 1, branchId: 1, startsAt: '07:00', endsAt: '10:00'),
          (weekday: 1, branchId: 1, startsAt: '09:00', endsAt: '12:00'),
        ]),
        refused('hours', 'Two windows on the same day overlap.'),
      );
      await expectLater(
        trainers.setWeek(4, const [(weekday: 1, branchId: 1, startsAt: '10:00', endsAt: '10:00')]),
        refused('hours', 'Each window must end after it starts, on a weekday.'),
      );
      expect(await trainers.setWeek(4, const []), isEmpty);
    });
  });
}
