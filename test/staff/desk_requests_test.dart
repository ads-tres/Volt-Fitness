import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/app/bootstrap.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/core/desk_settings.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/messages/domain/staff_message.dart';
import 'package:gym_mobile/staff/features/shifts/data/requests_repository.dart';
import 'package:gym_mobile/staff/features/shifts/data/shifts_repository.dart';
import 'package:gym_mobile/staff/features/shifts/domain/requests.dart';
import 'package:gym_mobile/staff/features/shifts/domain/shifts.dart';

import '../support/test_doubles.dart';

/// Asking for time off, days of leave left and swapping shifts (the gym
/// platform's ADR 0085).
void main() {
  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    FakeFrontDesk? fake,
    String phone = FakeFrontDesk.twoGymsPhone,
    String role = 'receptionist',
  }) async {
    final container = ProviderContainer.test(
      retry: noAutomaticRetry,
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: fake ?? FakeFrontDesk(latency: Duration.zero, now: () => testNow),
      ),
    );
    if (adapter != null) container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: adapter == null ? 'fake-desk-token:$phone' : '9|desk',
      name: 'Demo',
      gyms: [DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: role, worksAtAllBranches: false)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field], field, [message]));

  const main = {'id': 1, 'name': 'Main Branch'};
  Map<String, Object?> request({String status = 'waiting', Object? kind = 'annual', bool canAnswer = false}) => {
    'id': 12,
    'staff': {'id': 31, 'name': 'Hana Girma'},
    'kind': kind,
    'starts_on': '2026-12-09',
    'ends_on': '2026-12-12',
    'reason': 'Family',
    'status': status,
    'answered_by': null,
    'answered_at': null,
    'answer_note': null,
    'can_answer': canAnswer,
    'can_withdraw': !canAnswer,
  };
  Map<String, Object?> times(String day, int from, int to) => {
    'day': day,
    'starts_at': '${day}T${'$from'.padLeft(2, '0')}:00:00+03:00',
    'ends_at': '${day}T${'$to'.padLeft(2, '0')}:00:00+03:00',
    'branch': main,
  };

  group('from the API', () {
    test('reads requests a page at a time, and what one of them means', () async {
      final adapter = StubAdapter(
        (sent) => sent.path.endsWith('/leave-requests')
            ? jsonResponse(200, {
                'data': [request(), request(status: 'something_new', kind: null)],
                'meta': {'current_page': sent.queryParameters['page'], 'last_page': 2, 'total': 52},
              })
            : jsonResponse(200, {
                'data': {
                  ...request(canAnswer: true),
                  'days': 4,
                  'minutes': 1920,
                  'left_after': [
                    {'ends_on': '2026-12-31', 'left': -1},
                  ],
                  'sessions': 2,
                  'classes': 1,
                  'others_off': ['Liya Mekonnen'],
                },
              }),
      );
      final requests = (await desk(adapter: adapter)).read(requestsRepositoryProvider);

      final first = await requests.timeOff();
      expect(first.hasMore, isTrue, reason: 'the API sends no links here, only the last page');
      expect((await requests.timeOff(page: 2)).hasMore, isFalse);
      final [waiting, odd] = first.items;
      expect(
        (waiting.id, waiting.staff.name, waiting.kind, waiting.reason),
        (12, 'Hana Girma', LeaveKind.annual, 'Family'),
      );
      expect((waiting.startsOn, waiting.endsOn), (const LocalDate(2026, 12, 9), const LocalDate(2026, 12, 12)));
      expect((waiting.status, waiting.canAnswer, waiting.canWithdraw), (LeaveStatus.waiting, false, true));
      expect((odd.status, odd.kind), (LeaveStatus.unknown, null));

      final (request: one, :meaning) = await requests.oneTimeOff(12);
      expect(one.canAnswer, isTrue);
      expect((meaning.days, meaning.minutes, meaning.sessions, meaning.classes), (4, 1920, 2, 1));
      expect(meaning.leftAfter.single, (endsOn: const LocalDate(2026, 12, 31), left: -1));
      expect(meaning.othersOff, ['Liya Mekonnen']);
      expect(adapter.requests.map((sent) => sent.path).toSet(), {
        '/organizations/demo-gym/leave-requests',
        '/organizations/demo-gym/leave-requests/12',
      });
    });

    test('asks, answers and takes back with what the API takes', () async {
      final adapter = StubAdapter((sent) => jsonResponse(sent.path.endsWith('s') ? 201 : 200, {'data': request()}));
      final requests = (await desk(adapter: adapter)).read(requestsRepositoryProvider);
      await requests.askForTimeOff(
        kind: LeaveKind.sick,
        startsOn: const LocalDate(2026, 12, 9),
        endsOn: const LocalDate(2026, 12, 12),
        reason: ' ',
      );
      await requests.withdrawTimeOff(12);
      await requests.approveTimeOff(12);
      await requests.refuseTimeOff(12, note: ' Two others are off ');
      await requests.offerToEveryone(41);
      await requests.askToSwap(41, colleagueId: 32, backShiftId: 77, note: 'An exam');
      await requests.askToSwap(41, colleagueId: 32);
      await requests.acceptSwap(5);
      await requests.declineSwap(5);
      await requests.withdrawSwap(5);
      await requests.approveSwap(5);
      await requests.refuseSwap(5, note: '');
      await requests.setLeave(31, daysAYear: null, extraDays: 2, day: const LocalDate(2026, 1, 1));

      const gym = '/organizations/demo-gym';
      expect(
        [for (final sent in adapter.requests) (sent.method, sent.path.substring(gym.length))],
        [
          ('POST', '/leave-requests'),
          ('POST', '/leave-requests/12/withdraw'),
          ('POST', '/leave-requests/12/approve'),
          ('POST', '/leave-requests/12/refuse'),
          ('POST', '/shift-swaps'),
          ('POST', '/shift-swaps'),
          ('POST', '/shift-swaps'),
          ('POST', '/shift-swaps/5/accept'),
          ('POST', '/shift-swaps/5/decline'),
          ('POST', '/shift-swaps/5/withdraw'),
          ('POST', '/shift-swaps/5/approve'),
          ('POST', '/shift-swaps/5/refuse'),
          ('PUT', '/staff/31/leave'),
        ],
      );
      final bodies = [for (final sent in adapter.requests) sent.data];
      expect(bodies[0], {
        'kind': 'sick',
        'starts_on': '2026-12-09',
        'ends_on': '2026-12-12',
      }, reason: 'no empty reason');
      expect(bodies[3], {'note': 'Two others are off'});
      expect(bodies[4], {'shift_id': 41, 'for_everyone': true});
      expect(bodies[5], {'shift_id': 41, 'colleague_staff_id': 32, 'back_shift_id': 77, 'note': 'An exam'});
      expect(bodies[6], {'shift_id': 41, 'colleague_staff_id': 32});
      expect(bodies[11], isEmpty);
      expect(bodies[12], {
        'days_a_year': null,
        'extra_days': 2,
        'day': '2026-01-01',
      }, reason: "null is the gym's number");
    });

    test('reads the days of leave, their own and everyone\'s', () async {
      const figures = {
        'allowed': 18,
        'days_a_year': null,
        'extra_days': 2,
        'annual': 19,
        'left': -1,
        'sick': 3,
        'unpaid': 0,
        'other': 1,
      };
      const year = {'starts_on': '2026-07-08', 'ends_on': '2027-07-07'};
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          ...year,
          'data': sent.path.endsWith('/mine')
              ? figures
              : [
                  {
                    'staff': {'id': 31, 'name': 'Hana Girma', 'role': 'receptionist'},
                    ...figures,
                    'days_a_year': 16,
                  },
                ],
        }),
      );
      final requests = (await desk(adapter: adapter)).read(requestsRepositoryProvider);
      final mine = await requests.myLeave();
      expect((mine.startsOn, mine.endsOn), (const LocalDate(2026, 7, 8), const LocalDate(2027, 7, 7)));
      expect((mine.allowed, mine.left, mine.daysAYear, mine.extraDays), (18, -1, null, 2));
      expect([for (final kind in LeaveKind.values) mine.taken(kind)], [19, 3, 0, 1]);

      final everyone = await requests.everyonesLeave(day: const LocalDate(2027, 7, 8));
      expect(everyone.startsOn, const LocalDate(2026, 7, 8));
      expect((everyone.people.single.person.role, everyone.people.single.balance.daysAYear), ('receptionist', 16));
      expect(adapter.requests.map((sent) => sent.queryParameters), [
        <String, Object?>{},
        {'day': '2027-07-08'},
      ]);
    });

    test('reads swaps and who a shift could be swapped with', () async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'data': sent.path.endsWith('/colleagues')
              ? [
                  {
                    'id': 32,
                    'name': 'Liya Mekonnen',
                    'can_take': false,
                    'exchanges': [
                      {'id': 77, ...times('2026-12-10', 14, 22)},
                    ],
                  },
                ]
              : [
                  {
                    'id': 5,
                    'status': 'asked',
                    'staff': {'id': 31, 'name': 'Hana Girma'},
                    'is_for_everyone': false,
                    'colleague': {'id': 32, 'name': 'Liya Mekonnen'},
                    'shift': times('2026-12-09', 6, 14),
                    'in_return': times('2026-12-10', 14, 22),
                    'note': 'An exam',
                    'answered_by': null,
                    'answered_at': null,
                    'answer_note': null,
                    'can_accept': false,
                    'can_decline': false,
                    'can_withdraw': true,
                    'can_approve': false,
                  },
                  {
                    'id': 4,
                    'status': 'refused',
                    'staff': {'id': 33, 'name': 'Selam'},
                    'is_for_everyone': true,
                    'colleague': null,
                    'shift': times('2026-12-09', 6, 14),
                    'in_return': null,
                    'note': null,
                    'answered_by': 'Demo Owner',
                    'answered_at': '2026-12-01T10:00:00+03:00',
                    'answer_note': 'Too close',
                    'can_accept': false,
                    'can_decline': false,
                    'can_withdraw': false,
                    'can_approve': false,
                  },
                ],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 2},
        }),
      );
      final requests = (await desk(adapter: adapter)).read(requestsRepositoryProvider);
      final [open, old] = (await requests.swaps()).items;
      expect((open.status, open.isOpen, open.waitsForMe), (SwapStatus.asked, true, false));
      expect((open.staff.name, open.colleague?.name, open.note), ('Hana Girma', 'Liya Mekonnen', 'An exam'));
      expect((open.shift.startsAt, open.shift.endsAt), (DateTime.utc(2026, 12, 9, 3), DateTime.utc(2026, 12, 9, 11)));
      expect(open.inReturn?.day, const LocalDate(2026, 12, 10));
      expect((old.isOpen, old.isForEveryone, old.colleague, old.inReturn), (false, true, null, null));
      expect((old.answeredBy, old.answerNote), ('Demo Owner', 'Too close'));

      final colleague = (await requests.colleaguesFor(41)).single;
      expect((colleague.name, colleague.canTake, colleague.exchanges.single.id), ('Liya Mekonnen', false, 77));
      expect(adapter.requests.last.path, '/organizations/demo-gym/shifts/41/colleagues');
    });
  });

  test('a shift is in a swap as whoever asked, or as the colleague exchanging theirs', () {
    StaffShift mine(int day, {int branchId = 1}) => StaffShift(
      id: day,
      day: LocalDate(2026, 12, day),
      startsAt: DateTime.utc(2026, 12, day, 3),
      endsAt: DateTime.utc(2026, 12, day, 11),
      minutes: 480,
      branch: (id: branchId, name: 'Main Branch'),
      state: ShiftState.toCome,
    );
    SwapShift on(int day) => (
      day: LocalDate(2026, 12, day),
      startsAt: DateTime.utc(2026, 12, day, 3),
      endsAt: DateTime.utc(2026, 12, day, 11),
      branch: (id: 1, name: 'Main Branch'),
    );
    ShiftSwap swap({SwapStatus status = SwapStatus.asked, bool iAsked = false, bool iAmAsked = false}) => ShiftSwap(
      id: 1,
      status: status,
      staff: (id: 31, name: 'Hana'),
      colleague: (id: 32, name: 'Liya'),
      shift: on(9),
      inReturn: on(10),
      canWithdraw: iAsked,
      canDecline: iAmAsked,
    );
    expect(swap(iAsked: true).holds(mine(9)), isTrue);
    expect(swap(iAsked: true).holds(mine(10)), isFalse, reason: "that one is the colleague's");
    expect(swap(iAsked: true).holds(mine(9, branchId: 2)), isFalse);
    expect(swap(iAmAsked: true).holds(mine(10)), isTrue);
    expect(swap(iAmAsked: true).holds(mine(9)), isFalse);
    expect(swap(status: SwapStatus.lapsed, iAsked: true).holds(mine(9)), isFalse);
    expect(swap().holds(mine(9)), isFalse, reason: 'a manager only approves it');
  });

  test('what each role does, and what a gym only finishing with shifts still allows', () async {
    Future<RequestRights> rights(String role, {String shifts = 'included'}) async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': shifts};
      final container = await desk(fake: fake, phone: FakeFrontDesk.staffPhone, role: role);
      await container.read(deskPackageLoadProvider.future);
      return container.read(requestRightsProvider);
    }

    final owner = await rights('owner');
    expect(
      (owner.mayAsk, owner.maySwap, owner.seesSwaps, owner.answers, owner.maySetLeave),
      (false, false, true, true, true),
    );
    final manager = await rights('manager');
    expect((manager.mayAsk, manager.maySwap, manager.answers, manager.isOwner), (true, true, true, false));
    final trainer = await rights('trainer');
    expect((trainer.mayAsk, trainer.isTrainer, trainer.maySwap, trainer.seesSwaps), (true, true, false, false));
    final accountant = await rights('accountant');
    expect((accountant.mayAsk, accountant.maySwap, accountant.answers), (true, true, false));
    final finishing = await rights('manager', shifts: 'finishing');
    expect((finishing.mayAsk, finishing.maySwap, finishing.maySetLeave), (false, false, false));
    expect((finishing.answers, finishing.seesSwaps), (true, true), reason: 'what waits is still answered');
  });

  test('every message about time off and swaps says which', () {
    StaffMessage message(String type, Map<String, Object?> data) =>
        StaffMessage(id: 'x', type: type, title: '', body: '', createdAt: testNow, data: data);
    expect(message('staff_time_off_asked', {'leave_request_id': '12'}).idOf('leave_request_id'), 12);
    expect(message('staff_swap_asked', {'shift_swap_id': '5'}).idOf('shift_swap_id'), 5);
    expect(StaffMessage.aboutTimeOff, hasLength(3));
    expect(StaffMessage.aboutSwaps, hasLength(10));
  });

  group('at the fake gym', () {
    late FakeFrontDesk fake;
    setUp(() => fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow));
    Future<RequestsRepository> as(String phone) async =>
        (await desk(fake: fake, phone: phone)).read(requestsRepositoryProvider);
    LocalDate inDays(int days) => LocalDate.of(testNow).addDays(days);

    Future<List<StaffShift>> shiftsOf(String phone) async =>
        (await desk(fake: fake, phone: phone)).read(shiftsRepositoryProvider).mine(from: LocalDate.of(testNow));

    test('approved time off takes days, shifts and a trainer\'s sessions', () async {
      final trainer = await as(FakeFrontDesk.trainerPhone);
      final owner = await as(FakeFrontDesk.staffPhone);
      final waiting = (await owner.timeOff()).items.first;
      expect((waiting.staff.name, waiting.status, waiting.canAnswer), ('Dawit Tesfaye', LeaveStatus.waiting, true));
      final theirs = await trainer.oneTimeOff(waiting.id);
      expect((theirs.request.canAnswer, theirs.request.canWithdraw, theirs.meaning.othersOff), (false, true, null));

      final meaning = (await owner.oneTimeOff(waiting.id)).meaning;
      expect((meaning.days, meaning.minutes, meaning.sessions, meaning.classes), (2, 12 * 60, 1, 2));
      expect(meaning.leftAfter.single.left, -1);
      expect(meaning.othersOff, ['Liya Mekonnen']);

      expect((await trainer.myLeave()).left, 1);
      await owner.approveTimeOff(waiting.id);
      expect((await trainer.myLeave()).left, -1, reason: 'more than is left is allowed');
      final days = (await shiftsOf(FakeFrontDesk.trainerPhone)).map((shift) => shift.day).toSet();
      expect(days, isNot(contains(inDays(2))));
      expect(days, contains(inDays(1)));
      await expectLater(
        owner.refuseTimeOff(waiting.id),
        refused('request', 'This was answered or taken back already.'),
      );
    });

    test('asking is refused in the API\'s words, and one waiting can be taken back', () async {
      final receptionist = await as(FakeFrontDesk.twoGymsPhone);
      Future<LeaveRequest> ask(RequestsRepository who, int from, int to) =>
          who.askForTimeOff(kind: LeaveKind.annual, startsOn: inDays(from), endsOn: inDays(to));
      final asked = await ask(receptionist, 7, 8);
      await expectLater(
        ask(receptionist, 8, 9),
        refused('starts_on', 'You asked for time off on some of these days already. Take that back first.'),
      );
      await receptionist.withdrawTimeOff(asked.id);
      expect((await receptionist.oneTimeOff(asked.id)).request.status, LeaveStatus.withdrawn);
      await ask(receptionist, 8, 9);
      await ask(receptionist, -30, -30);
      await expectLater(
        ask(await as(FakeFrontDesk.trainerPhone), -1, 0),
        refused('starts_on', 'Time off can start today at the earliest.'),
      );
      await expectLater(ask(await as(FakeFrontDesk.staffPhone), 1, 1), throwsA(isA<ForbiddenFailure>()));
      expect((await receptionist.timeOff()).items.map((request) => request.staff.name).toSet(), {'Demo Receptionist'});
    });

    test('a swap changes the rota once the colleague agrees and the owner approves', () async {
      final receptionist = await as(FakeFrontDesk.twoGymsPhone);
      final liya = await as(FakeFrontDesk.eveningPhone);
      final owner = await as(FakeFrontDesk.staffPhone);
      // Thursday, which Liya has off.
      final shift = (await shiftsOf(FakeFrontDesk.twoGymsPhone)).firstWhere((shift) => shift.day == inDays(1));
      final colleague = (await receptionist.colleaguesFor(shift.id)).single;
      expect((colleague.name, colleague.canTake), ('Liya Mekonnen', true));
      final back = colleague.exchanges.first;
      await receptionist.askToSwap(shift.id, colleagueId: colleague.id, backShiftId: back.id);
      await expectLater(
        receptionist.offerToEveryone(shift.id),
        refused(
          'shift_id',
          'One of these shifts is in another swap already. That one is answered or taken back first.',
        ),
      );

      final id = (await liya.swaps()).items.first.id;
      expect((await owner.swaps()).items.map((swap) => swap.id), isNot(contains(id)), reason: 'not agreed yet');
      await liya.acceptSwap(id);
      expect((await shiftsOf(FakeFrontDesk.twoGymsPhone)).map((shift) => shift.id), contains(shift.id));
      await owner.approveSwap(id);

      final mine = {for (final shift in await shiftsOf(FakeFrontDesk.twoGymsPhone)) shift.startsAt: shift};
      expect(mine.keys, isNot(contains(shift.startsAt)));
      expect(mine[back.shift.startsAt]?.swappedWith, 'Liya Mekonnen');
      final theirs = {for (final shift in await shiftsOf(FakeFrontDesk.eveningPhone)) shift.startsAt: shift};
      expect(theirs[shift.startsAt]?.swappedWith, 'Demo Receptionist');
      expect((await receptionist.swaps()).items.first.status, SwapStatus.approved);
    });

    test('an offered shift goes to the first to agree, and ends when it is no longer theirs', () async {
      final receptionist = await as(FakeFrontDesk.twoGymsPhone);
      final liya = await as(FakeFrontDesk.eveningPhone);
      final offered = (await receptionist.swaps()).items.firstWhere((swap) => swap.isForEveryone);
      expect((offered.staff.name, offered.colleague, offered.canAccept), ('Liya Mekonnen', null, true));
      await receptionist.acceptSwap(offered.id);
      final taken = (await liya.swaps()).items.firstWhere((swap) => swap.id == offered.id);
      expect(
        (taken.status, taken.colleague?.name, taken.canWithdraw),
        (SwapStatus.accepted, 'Demo Receptionist', true),
      );
      await liya.withdrawSwap(offered.id);
      await expectLater(
        receptionist.declineSwap(offered.id),
        refused('request', 'This was answered or taken back already.'),
      );

      // Time off the day of a swap ends it.
      final agreed = (await receptionist.swaps()).items.firstWhere((swap) => swap.status == SwapStatus.accepted);
      final asked = await receptionist.askForTimeOff(
        kind: LeaveKind.other,
        startsOn: agreed.shift.day,
        endsOn: agreed.shift.day,
      );
      final owner = await as(FakeFrontDesk.staffPhone);
      await owner.approveTimeOff(asked.id);
      expect((await owner.swaps()).items.firstWhere((swap) => swap.id == agreed.id).status, SwapStatus.lapsed);
    });

    test('the owner sets how many days someone has, for a year or for good', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      Future<LeaveBalance> dawit([int? year]) async =>
          (await owner.everyonesLeave(day: year == null ? null : LocalDate(year, 5, 1))).people
              .firstWhere((each) => each.person.name == 'Dawit Tesfaye')
              .balance;
      expect(((await dawit()).allowed, (await dawit()).left), (18, 1));
      await owner.setLeave(4, daysAYear: 20, extraDays: 0, day: const LocalDate(2026, 1, 1));
      expect(((await dawit()).allowed, (await dawit()).daysAYear), (20, 20));
      expect((await dawit(2027)).allowed, 20);
      await owner.setLeave(4, daysAYear: null, extraDays: 3, day: const LocalDate(2027, 1, 1));
      expect(((await dawit()).allowed, (await dawit(2027)).allowed), (16, 19));
      await expectLater((await as(FakeFrontDesk.twoGymsPhone)).everyonesLeave(), throwsA(isA<ForbiddenFailure>()));
    });

    test('a gym finishing with shifts answers what waits, and starts nothing new', () async {
      fake.features = {'shifts': 'finishing'};
      final receptionist = await as(FakeFrontDesk.twoGymsPhone);
      final owner = await as(FakeFrontDesk.staffPhone);
      final shift = (await shiftsOf(FakeFrontDesk.twoGymsPhone)).firstWhere((shift) => shift.day == inDays(1));
      final refusal = throwsA(isA<ForbiddenFailure>().having((failure) => failure.code, 'code', 'NOT_IN_PACKAGE'));
      await expectLater(receptionist.colleaguesFor(shift.id), refusal);
      await expectLater(receptionist.offerToEveryone(shift.id), refusal);
      await expectLater(
        receptionist.askForTimeOff(kind: LeaveKind.sick, startsOn: inDays(1), endsOn: inDays(1)),
        refusal,
      );
      await expectLater(owner.setLeave(4, daysAYear: 1, extraDays: 0, day: inDays(0)), refusal);
      await owner.approveSwap(2);
      await owner.approveTimeOff(4);
      expect((await receptionist.myLeave()).left, 11);
    });
  });
}
