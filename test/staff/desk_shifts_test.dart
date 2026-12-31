import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/app/bootstrap.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/messages/domain/staff_message.dart';
import 'package:gym_mobile/staff/features/shifts/data/shifts_repository.dart';
import 'package:gym_mobile/staff/features/shifts/domain/shifts.dart';

import '../support/test_doubles.dart';

/// Their own shifts and hours, clocking in and out, and who is in (the gym
/// platform's ADR 0079).
void main() {
  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    FakeFrontDesk? fake,
    String phone = FakeFrontDesk.twoGymsPhone,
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
      gyms: [const DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: 'receptionist', worksAtAllBranches: false)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refusedCode(String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors['code'], 'code', [message]));

  const main = {'id': 1, 'name': 'Main Branch'};

  test('reads shifts and the month as the API sends them', () async {
    final adapter = StubAdapter(
      (request) => request.path.endsWith('/my-shifts')
          ? jsonResponse(200, {
              'data': [
                {
                  'id': 41,
                  'day': '2026-10-13',
                  'starts_at': '2026-10-13T22:00:00+03:00',
                  'ends_at': '2026-10-14T06:00:00+03:00',
                  'minutes': 480,
                  'branch': main,
                  'state': 'worked',
                  'came_at': '2026-10-13T22:25:00+03:00',
                  'went_at': '2026-10-14T05:30:00+03:00',
                  'minutes_late': 25,
                  'minutes_early': 30,
                  'changed': true,
                  'swapped_with': 'Hana Girma',
                  'note': 'Nights this week',
                },
                {
                  'id': 42,
                  'day': '2026-10-15',
                  'starts_at': '2026-10-15T08:00:00+03:00',
                  'ends_at': '2026-10-15T16:00:00+03:00',
                  'minutes': 480,
                  'branch': main,
                  'state': 'something_new',
                  'came_at': null,
                  'went_at': null,
                  'minutes_late': 0,
                  'minutes_early': 0,
                  'changed': false,
                  'swapped_with': null,
                  'note': null,
                },
              ],
            })
          : jsonResponse(200, {
              'month': '2026-10',
              'data': {
                'shifts': 9,
                'planned_minutes': 4320,
                'worked_minutes': 4200,
                'extra_minutes': 60,
                'times_late': 2,
                'late_minutes': 35,
                'times_left_early': 1,
                'early_minutes': 30,
                'missed': 1,
                'to_check': 1,
              },
            }),
    );
    final shifts = (await desk(adapter: adapter)).read(shiftsRepositoryProvider);

    final [night, next] = await shifts.mine(from: const LocalDate(2026, 10, 13));
    expect(night.day, const LocalDate(2026, 10, 13), reason: "the gym's day it starts on");
    expect((night.startsAt, night.endsAt), (DateTime.utc(2026, 10, 13, 19), DateTime.utc(2026, 10, 14, 3)));
    expect((night.cameAt, night.wentAt), (DateTime.utc(2026, 10, 13, 19, 25), DateTime.utc(2026, 10, 14, 2, 30)));
    expect((night.state, night.minutesLate, night.minutesEarly), (ShiftState.worked, 25, 30));
    expect((night.changed, night.swappedWith, night.note), (true, 'Hana Girma', 'Nights this week'));
    expect(next.state, ShiftState.notChecked, reason: 'a state the app does not know says nothing');

    final hours = await shifts.hours(const LocalDate(2026, 10, 1));
    expect((hours.shifts, hours.plannedMinutes, hours.workedMinutes, hours.extraMinutes), (9, 4320, 4200, 60));
    expect((hours.timesLate, hours.lateMinutes, hours.timesLeftEarly, hours.earlyMinutes), (2, 35, 1, 30));
    expect((hours.missed, hours.toCheck), (1, 1));

    final [mine, month] = adapter.requests;
    expect(mine.path, '/organizations/demo-gym/my-shifts');
    expect(mine.queryParameters, {'from': '2026-10-13'});
    expect(month.path, '/organizations/demo-gym/staff-hours/mine');
    expect(month.queryParameters, {'month': '2026-10'});
  });

  test('clocking in and out sends the code once, with the branch only on the way in', () async {
    Map<String, Object?> time({String? outAt}) => {
      'id': 7,
      'branch': main,
      'clocked_in_at': '2026-10-14T08:02:00+03:00',
      'clocked_out_at': outAt,
      'minutes': outAt == null ? null : 478,
    };
    final adapter = StubAdapter(
      (request) => switch (request.path.split('/').last) {
        'clock-in' when request.method == 'POST' => jsonResponse(201, {'data': time()}),
        'clock-out' => jsonResponse(200, {'data': time(outAt: '2026-10-14T16:00:00+03:00')}),
        'staff-in-now' => jsonResponse(200, {
          'data': [
            {
              'staff': {'id': 2, 'name': 'Hana Girma', 'role': 'receptionist'},
              'branch': main,
              'clocked_in_at': '2026-10-14T08:02:00+03:00',
            },
            {'staff': null, 'branch': main, 'clocked_in_at': '2026-10-14T08:10:00+03:00'},
          ],
          'late': [
            {
              'shift_id': 41,
              'staff': {'id': 3, 'name': 'Liya Mekonnen', 'role': 'trainer'},
              'branch': main,
              'starts_at': '2026-10-14T07:00:00+03:00',
              'ends_at': '2026-10-14T11:00:00+03:00',
            },
          ],
        }),
        _ => jsonResponse(200, {
          'data': {
            'clocked_in': null,
            'branches': [main],
            'shift': {
              'id': 41,
              'branch': main,
              'starts_at': '2026-10-14T08:00:00+03:00',
              'ends_at': '2026-10-14T16:00:00+03:00',
            },
          },
        }),
      },
    );
    final shifts = (await desk(adapter: adapter)).read(shiftsRepositoryProvider);

    final status = await shifts.clockStatus();
    expect((status.isIn, status.canClock, status.shift?.startsAt), (false, true, DateTime.utc(2026, 10, 14, 5)));
    final came = await shifts.clockIn(branchId: 1, code: '0482');
    expect((came.inAt, came.outAt, came.minutes), (DateTime.utc(2026, 10, 14, 5, 2), null, null));
    final went = await shifts.clockOut(code: '9917');
    expect((went.outAt, went.minutes), (DateTime.utc(2026, 10, 14, 13), 478));

    final posts = adapter.requests.where((request) => request.method == 'POST');
    expect(
      [for (final post in posts) (post.path, post.data)].toString(),
      [
        ('/organizations/demo-gym/clock-in', {'branch_id': 1, 'code': '0482'}),
        ('/organizations/demo-gym/clock-out', {'code': '9917'}),
      ].toString(),
    );

    final inNow = await shifts.inNow();
    expect(inNow.people.map((each) => each.person.name), ['Hana Girma', ''], reason: 'someone removed since');
    expect(inNow.late!.single.person, (id: 3, name: 'Liya Mekonnen', role: 'trainer'));
  });

  test('they clock in at their shift\'s branch, else the desk\'s, else the only one', () {
    const bole = (id: 2, name: 'Bole Branch'), airport = (id: 3, name: 'Airport');
    ShiftNow at(ShiftBranch branch) =>
        (id: 1, branch: branch, startsAt: DateTime.utc(2026, 10, 14, 5), endsAt: DateTime.utc(2026, 10, 14, 13));
    int? of(List<ShiftBranch> branches, {ShiftNow? shift, int? desk}) =>
        ClockStatus(branches: branches, shift: shift).branchFor(desk);

    expect(of([bole, airport], shift: at(airport), desk: 2), 3);
    expect(of([bole, airport], shift: at((id: 9, name: 'No screen')), desk: 2), 2);
    expect(of([bole], desk: 9), 2);
    expect(of([bole, airport], desk: 9), isNull, reason: 'they choose');
    expect(of([], desk: 2), isNull);
    expect(const ClockStatus().canClock, isFalse);
  });

  test('a message says from which day the shifts changed', () {
    StaffMessage message(Map<String, Object?> data) =>
        StaffMessage(id: '1', type: 'staff_day_changed', title: '', body: '', createdAt: testNow, data: data);
    expect(message({'shifts_from': '2026-10-19'}).dayOf('shifts_from'), '2026-10-19');
    expect(message({'shifts_from': 'soon'}).dayOf('shifts_from'), isNull);
    expect(message({}).dayOf('shifts_from'), isNull);
  });

  group('with the fake front desk', () {
    test('the last days say how they went, and the month adds them up', () async {
      final shifts = (await desk()).read(shiftsRepositoryProvider);
      final past = await shifts.mine(from: const LocalDate(2026, 10, 5), to: const LocalDate(2026, 10, 14));
      expect(
        [for (final shift in past) (shift.day.day, shift.state, shift.minutesLate, shift.minutesEarly)],
        [
          (5, ShiftState.worked, 0, 0),
          (6, ShiftState.worked, 0, 0),
          (7, ShiftState.worked, 0, 0),
          (8, ShiftState.missed, 0, 0),
          (9, ShiftState.worked, 0, 0),
          (10, ShiftState.worked, 0, 40),
          (12, ShiftState.worked, 0, 0),
          (13, ShiftState.worked, 22, 0),
          (14, ShiftState.late, 90, 0),
        ],
      );

      final hours = await shifts.hours(const LocalDate(2026, 10, 1));
      expect((hours.shifts, hours.plannedMinutes, hours.workedMinutes), (11, 11 * 480, 4764));
      expect((hours.timesLate, hours.lateMinutes, hours.timesLeftEarly, hours.earlyMinutes), (2, 44, 1, 40));
      expect((hours.missed, hours.toCheck, hours.extraMinutes), (1, 1, 0));
    });

    test('a trainer\'s shifts follow their hours and time off', () async {
      final shifts = (await desk(phone: FakeFrontDesk.trainerPhone)).read(shiftsRepositoryProvider);
      final [morning, afternoon] = await shifts.mine(
        from: const LocalDate(2026, 10, 14),
        to: const LocalDate(2026, 10, 14),
      );
      expect((morning.state, morning.minutes), (ShiftState.inside, 240));
      expect((afternoon.state, afternoon.startsAt.toLocal().hour), (ShiftState.toCome, 15));
      // Off from 3 to 5 November.
      final ahead = await shifts.mine(from: const LocalDate(2026, 11, 2));
      expect({for (final shift in ahead) shift.day.day}.take(2), [2, 6]);
    });

    test('five wrong codes and they wait ten minutes, even with the right one', () async {
      var now = testNow;
      final shifts = (await desk(
        fake: FakeFrontDesk(latency: Duration.zero, now: () => now),
      )).read(shiftsRepositoryProvider);
      Future<ClockedTime> tryCode(String code) => shifts.clockIn(branchId: 1, code: code);

      for (var tries = 0; tries < 5; tries++) {
        await expectLater(
          tryCode('0000'),
          refusedCode("That isn't the code on the screen at Main Branch now. It changes every minute."),
        );
      }
      now = testNow.add(const Duration(minutes: 3));
      await expectLater(
        tryCode(FakeFrontDesk.clockInCode),
        refusedCode('Too many wrong codes. Try again in 7 minutes.'),
      );
      now = testNow.add(const Duration(minutes: 10));
      expect((await tryCode(FakeFrontDesk.clockInCode)).inAt, now.toUtc());
      await expectLater(
        tryCode(FakeFrontDesk.clockInCode),
        refusedCode('You are clocked in already. Clock out first.'),
      );
    });

    test('someone late is in once they clock in, and only those who see the rota are told', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
      final owner = (await desk(fake: fake, phone: FakeFrontDesk.staffPhone)).read(shiftsRepositoryProvider);
      final receptionist = (await desk(fake: fake)).read(shiftsRepositoryProvider);

      var seen = await owner.inNow();
      expect(
        [for (final each in seen.people) (each.person.name, each.branch.name)],
        [('Dawit Tesfaye', 'Main Branch'), ('Sara Alemu', 'Bole Branch')],
      );
      expect(seen.late!.map((each) => each.person.name), ['Demo Receptionist']);
      final theirs = await receptionist.inNow();
      expect(theirs.people.map((each) => each.person.name), ['Dawit Tesfaye'], reason: 'at their branch');
      expect(theirs.late, isNull);

      await receptionist.clockIn(branchId: 1, code: FakeFrontDesk.clockInCode);
      seen = await owner.inNow();
      expect(seen.people.map((each) => each.person.name), contains('Demo Receptionist'));
      expect(seen.late, isEmpty);
    });

    test('a gym finishing with shifts lets them out, but nobody in', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': 'finishing'};
      final trainer = (await desk(fake: fake, phone: FakeFrontDesk.trainerPhone)).read(shiftsRepositoryProvider);
      expect((await trainer.clockStatus()).canClock, isTrue);
      expect((await trainer.clockOut(code: FakeFrontDesk.clockInCode)).minutes, 154);
      expect((await trainer.clockStatus()).canClock, isFalse);
      await expectLater(
        trainer.clockIn(branchId: 1, code: FakeFrontDesk.clockInCode),
        throwsA(isA<ForbiddenFailure>()),
      );
    });

    test('a gym without shifts is not asked whether they are in', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': 'not_included'};
      final container = await desk(fake: fake);
      container.listen(clockStatusProvider, (_, _) {});
      expect(await container.read(clockStatusProvider.future), isNull);
      await expectLater(
        container.read(shiftsRepositoryProvider).clockStatus(),
        throwsA(isA<ForbiddenFailure>()),
        reason: 'the API would refuse it',
      );
    });
  });
}
