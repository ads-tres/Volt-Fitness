import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/app/bootstrap.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/core/desk_settings.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/shifts/data/requests_repository.dart';
import 'package:gym_mobile/staff/features/shifts/data/rota_repository.dart';
import 'package:gym_mobile/staff/features/shifts/data/shifts_repository.dart';
import 'package:gym_mobile/staff/features/shifts/domain/requests.dart';
import 'package:gym_mobile/staff/features/shifts/domain/rota.dart';
import 'package:gym_mobile/staff/features/shifts/domain/shifts.dart';

import '../support/test_doubles.dart';

/// The rota, hours worked and correcting times (the gym platform's ADR
/// 0079).
void main() {
  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    FakeFrontDesk? fake,
    String phone = FakeFrontDesk.staffPhone,
    String role = 'owner',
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
      gyms: [DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: role, worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, Object message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field]?.single, field, message));

  const main = {'id': 1, 'name': 'Main Branch'};

  group('weeks and hours', () {
    test('a week starts on Monday', () {
      expect(mondayOf(const LocalDate(2026, 10, 14)), const LocalDate(2026, 10, 12));
      expect(mondayOf(const LocalDate(2026, 10, 12)), const LocalDate(2026, 10, 12));
      expect(mondayOf(const LocalDate(2026, 10, 18)), const LocalDate(2026, 10, 12));
      expect(mondayOf(const LocalDate(2027, 1, 1)), const LocalDate(2026, 12, 28));
    });

    test('hours that end earlier than they start run into the next morning', () {
      expect(minutesBetween('08:00', '16:30'), 510);
      expect(minutesBetween('22:00', '06:00'), 480);
      expect(minutesBetween('08:00', '08:00'), 0);
      expect(runsOvernight('22:00', '06:00'), isTrue);
      expect(runsOvernight('08:00', '16:00'), isFalse);
      expect(clockOfMinutes(24 * 60 + 90), '01:30');
    });

    test('weekdays with the same hours are together, and apart again when sent', () {
      final week = <WeekdayHours>[
        (weekday: 1, branchId: 1, startsAt: '08:00', endsAt: '12:00'),
        (weekday: 1, branchId: 1, startsAt: '16:00', endsAt: '20:00'),
        (weekday: 2, branchId: 1, startsAt: '08:00', endsAt: '12:00'),
        (weekday: 3, branchId: 2, startsAt: '08:00', endsAt: '12:00'),
      ];
      final groups = HoursOnDays.group(week);
      expect(
        [for (final each in groups) each.weekdays],
        [
          {1, 2},
          {1},
          {3},
        ],
      );
      expect(groups.first.minutes, 480);
      expect(HoursOnDays.spread(groups).toSet(), week.toSet());
    });
  });

  group('from the API', () {
    Map<String, Object?> shift({String state = 'worked', String from = '08:00', String to = '16:00'}) => {
      'id': 7,
      'day': '2026-10-14',
      'starts_at': '2026-10-14T$from:00+03:00',
      'ends_at': '2026-10-14T$to:00+03:00',
      'minutes': 480,
      'branch': main,
      'state': state,
      'came_at': null,
      'went_at': null,
      'minutes_late': 0,
      'minutes_early': 0,
      'changed': false,
      'swapped_with': null,
      'note': null,
    };

    test('reads a week: who works, by the clock of the gym, and who is off', () async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'starts_on': '2026-10-12',
          'ends_on': '2026-10-18',
          'last_day': '2026-11-10',
          'data': [
            {
              'staff': {'id': 2, 'name': 'Hana Girma', 'role': 'receptionist'},
              'minutes': 480,
              'shifts': [shift(state: 'to_come'), shift(state: 'off')],
              'time_off': [
                {'id': 5, 'starts_on': '2026-10-16', 'ends_on': '2026-10-20', 'reason': null, 'kind': null},
              ],
            },
          ],
        }),
      );
      final rota = (await desk(adapter: adapter)).read(rotaRepositoryProvider);
      final week = await rota.week(const LocalDate(2026, 10, 14), branchId: 2);
      expect(adapter.requests.single.path, endsWith('/rota'));
      expect(adapter.requests.single.queryParameters, {'day': '2026-10-14', 'branch_id': 2});
      expect(
        (week.startsOn, week.endsOn, week.lastDay),
        (const LocalDate(2026, 10, 12), const LocalDate(2026, 10, 18), const LocalDate(2026, 11, 10)),
      );
      final person = week.people.single;
      expect((person.person.name, person.minutes), ('Hana Girma', 480));
      final [ahead, off] = person.shiftsOn(const LocalDate(2026, 10, 14));
      expect((ahead.from, ahead.until, ahead.isOff), ('08:00', '16:00', false));
      expect((off.state, off.isOff), (ShiftState.off, true));
      expect(person.timeOffOn(const LocalDate(2026, 10, 15)), isNull);
      expect(person.timeOffOn(const LocalDate(2026, 10, 18))?.id, 5);
      expect(person.timeOffOn(const LocalDate(2026, 10, 18))?.kind, isNull);
    });

    test('sends a week, a day, days off and changes to shifts as the API takes them', () async {
      final adapter = StubAdapter((_) => jsonResponse(200, {'data': <Object?>[]}));
      final rota = (await desk(adapter: adapter)).read(rotaRepositoryProvider);
      await rota.usualWeek(2);
      await rota.setUsualWeek(2, [(weekday: 7, branchId: 1, startsAt: '22:00', endsAt: '06:00')]);
      await rota.setDay(2, const LocalDate(2026, 10, 15), [
        (branchId: 1, startsAt: '12:00', endsAt: '20:00'),
      ], note: '  Covering ');
      await rota.setDay(2, const LocalDate(2026, 10, 15), [], note: ' ');
      await rota.takeOff(7, note: 'No power');
      await rota.undo(7);
      await rota.addTimeOff(
        2,
        kind: LeaveKind.sick,
        startsOn: const LocalDate(2026, 10, 12),
        endsOn: const LocalDate(2026, 10, 13),
      );
      await rota.removeTimeOff(5);
      expect(
        [for (final sent in adapter.requests) (sent.method, sent.path.split('/demo-gym').last)],
        [
          ('GET', '/staff/2/week'),
          ('PUT', '/staff/2/week'),
          ('PUT', '/staff/2/shifts'),
          ('PUT', '/staff/2/shifts'),
          ('POST', '/shifts/7/take-off'),
          ('POST', '/shifts/7/undo'),
          ('POST', '/staff/2/time-off'),
          ('DELETE', '/staff-time-off/5'),
        ],
      );
      expect(adapter.requests[1].data, {
        'hours': [
          {'weekday': 7, 'branch_id': 1, 'starts_at': '22:00', 'ends_at': '06:00'},
        ],
      });
      expect(adapter.requests[2].data, {
        'day': '2026-10-15',
        'shifts': [
          {'branch_id': 1, 'starts_at': '12:00', 'ends_at': '20:00'},
        ],
        'note': 'Covering',
      });
      expect(adapter.requests[3].data, {'day': '2026-10-15', 'shifts': <Object?>[]});
      expect(adapter.requests[4].data, {'note': 'No power'});
      expect(adapter.requests[6].data, {'kind': 'sick', 'starts_on': '2026-10-12', 'ends_on': '2026-10-13'});
    });

    test('reads what everyone worked in a month, and who left the staff', () async {
      final adapter = StubAdapter(
        (_) => jsonResponse(200, {
          'month': '2026-10',
          'data': [
            {
              'staff': {'id': 2, 'name': 'Hana Girma', 'role': 'receptionist', 'archived': true},
              'shifts': 11,
              'planned_minutes': 5280,
              'worked_minutes': 5000,
              'extra_minutes': 0,
              'times_late': 2,
              'late_minutes': 44,
              'times_left_early': 0,
              'early_minutes': 0,
              'missed': 1,
              'to_check': 3,
            },
          ],
        }),
      );
      final hours = (await (await desk(
        adapter: adapter,
      )).read(rotaRepositoryProvider).hours(const LocalDate(2026, 10, 1))).single;
      expect(adapter.requests.single.queryParameters, {'month': '2026-10'});
      expect((hours.person.name, hours.archived, hours.hours.toCheck), ('Hana Girma', true, 3));
    });

    test('reads when staff came and went, with every correction', () async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'data': [
            {
              'id': 9,
              'staff': {'id': 2, 'name': 'Hana Girma'},
              'branch': main,
              'clocked_in_at': '2026-02-27T08:04:31+03:00',
              'clocked_out_at': '2026-02-27T08:04:31+03:00',
              'minutes': 0,
              'shift': null,
              'to_check': true,
              'recorded_by': {'id': 1, 'name': 'Selam'},
              'removed': false,
              'changes': [
                {
                  'by': 'Selam',
                  'at': '2026-02-27T18:00:00+03:00',
                  'reason': 'Phone was off',
                  'was_in_at': null,
                  'was_out_at': null,
                  'in_at': '2026-02-27T08:04:31+03:00',
                  'out_at': null,
                },
              ],
            },
          ],
          'meta': {'current_page': 2, 'last_page': 3, 'total': 120},
        }),
      );
      final page = await (await desk(adapter: adapter))
          .read(rotaRepositoryProvider)
          .times((filter: TimesFilter.toCheck, staffId: 2, branchId: 1, month: const LocalDate(2026, 2, 1)), page: 2);
      expect(adapter.requests.single.queryParameters, {
        'status': 'to_check',
        'staff_id': 2,
        'branch_id': 1,
        'from': '2026-02-01',
        'to': '2026-02-28',
        'page': 2,
      });
      final time = page.items.single;
      expect((time.inAt, time.isEndUnknown, time.recordedBy), (DateTime.utc(2026, 2, 27, 5, 4, 31), true, 'Selam'));
      expect(time.isCorrected, isFalse, reason: 'recorded by hand, not corrected since');
      expect((time.changes.single.wasInAt, time.changes.single.reason), (null, 'Phone was off'));
    });

    test('sends times with an offset, without fractions, and empty while they are in', () async {
      final adapter = StubAdapter((_) => jsonResponse(200, {'data': <String, Object?>{}}));
      final rota = (await desk(adapter: adapter)).read(rotaRepositoryProvider);
      await rota.recordTime(
        staffId: 2,
        branchId: 1,
        inAt: DateTime.utc(2026, 10, 14, 5, 0, 12, 345),
        outAt: null,
        reason: ' Phone was off ',
      );
      await rota.correctTime(
        9,
        inAt: DateTime.utc(2026, 10, 14, 5),
        outAt: DateTime.utc(2026, 10, 14, 13, 30),
        reason: 'Left later',
      );
      await rota.removeTime(9, reason: 'Twice');
      expect(adapter.requests[0].data, {
        'staff_id': 2,
        'branch_id': 1,
        'clocked_in_at': '2026-10-14T05:00:12+00:00',
        'clocked_out_at': null,
        'reason': 'Phone was off',
      });
      expect(adapter.requests[1].method, 'PATCH');
      expect(adapter.requests[1].path, endsWith('/clock-ins/9'));
      expect(adapter.requests[1].data, {
        'clocked_in_at': '2026-10-14T05:00:00+00:00',
        'clocked_out_at': '2026-10-14T13:30:00+00:00',
        'reason': 'Left later',
      });
      expect(adapter.requests[2].path, endsWith('/clock-ins/9/remove'));
      expect(adapter.requests[2].data, {'reason': 'Twice'});
    });
  });

  group('who may change what', () {
    Future<RotaRights> rights(String role, {String shifts = 'included'}) async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': shifts};
      final container = await desk(fake: fake, role: role);
      await container.read(deskPackageLoadProvider.future);
      return container.read(rotaRightsProvider);
    }

    /// The API gives a manager the days of leave of those they manage alone.
    Future<RotaRights> managersRights() async {
      const days = {'allowed': 16, 'extra_days': 0, 'annual': 0, 'left': 16, 'sick': 0, 'unpaid': 0, 'other': 0};
      final adapter = StubAdapter(
        (sent) => sent.path.endsWith('/settings')
            ? jsonResponse(200, {
                'data': {
                  'package': {
                    'features': {'shifts': 'included'},
                  },
                },
              })
            : jsonResponse(200, {
                'starts_on': '2026-01-01',
                'ends_on': '2026-12-31',
                'data': [
                  for (final (id, name, role) in const [
                    (8, 'Mulu', 'manager'),
                    (2, 'Hana', 'receptionist'),
                    (4, 'Dawit', 'trainer'),
                  ])
                    {
                      'staff': {'id': id, 'name': name, 'role': role},
                      ...days,
                    },
                ],
              }),
      );
      final container = await desk(adapter: adapter, role: 'manager');
      await container.read(deskPackageLoadProvider.future);
      container.listen(rotaRightsProvider, (_, _) {});
      expect(container.read(rotaRightsProvider).mayPlan(2), isFalse, reason: 'not known yet');
      await container.read(everyonesLeaveProvider(null).future);
      return container.read(rotaRightsProvider);
    }

    test('owners change everyone, themselves too', () async {
      final owner = await rights('owner');
      expect((owner.sees, owner.mayPlan(1), owner.mayCorrect(1), owner.mayRecord), (true, true, true, true));
    });

    test('managers change those they manage, but never what has passed of their own', () async {
      final manager = await managersRights();
      expect((manager.sees, manager.mayRecord), (true, true));
      expect((manager.mayPlan(2), manager.mayCorrect(2)), (true, true));
      expect((manager.mayPlan(8), manager.mayCorrect(8)), (true, false), reason: 'their own');
      expect((manager.mayPlan(1), manager.mayCorrect(1)), (false, false), reason: 'the owner');
    });

    test('accountants look, a gym finishing with shifts plans none, and nobody else sees the rota', () async {
      final accountant = await rights('accountant');
      expect(
        (accountant.sees, accountant.mayPlan(2), accountant.mayCorrect(2), accountant.mayRecord),
        (true, false, false, false),
      );
      final finishing = await rights('owner', shifts: 'finishing');
      expect(
        (finishing.sees, finishing.mayPlan(2), finishing.mayCorrect(2), finishing.mayRecord),
        (true, false, true, false),
      );
      expect((await rights('owner', shifts: 'not_included')).sees, isFalse);
      expect((await rights('receptionist')).sees, isFalse);
      expect((await rights('trainer')).sees, isFalse);
    });
  });

  group('the fake gym', () {
    late FakeFrontDesk fake;
    setUp(() => fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow));

    final today = LocalDate.of(testNow);
    LocalDate inDays(int days) => today.addDays(days);
    Future<RotaRepository> as(String phone) async =>
        (await desk(fake: fake, phone: phone)).read(rotaRepositoryProvider);
    Future<RotaPerson> person(RotaRepository rota, int id, LocalDate day) async =>
        (await rota.week(day)).people.firstWhere((each) => each.person.id == id);
    List<String> hoursOn(RotaPerson person, LocalDate day) => [
      for (final shift in person.shiftsOn(day))
        if (!shift.isOff) '${shift.from}-${shift.until}',
    ];

    test('shows the week of everyone at a branch, to those who see it', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      final week = await owner.week(today);
      expect(week.people.map((each) => each.person.name), [
        'Dawit Tesfaye',
        'Demo Accountant',
        'Demo Owner',
        'Demo Receptionist',
        'Liya Mekonnen',
        'Sara Alemu',
      ]);
      expect(week.lastDay, inDays(27));
      final receptionist = week.people[3];
      expect(receptionist.minutes, 6 * 480);
      final friday = receptionist.shiftsOn(inDays(2));
      expect(
        [for (final shift in friday) (shift.from, shift.isOff, shift.note)],
        [('08:00', true, 'Covering the evening'), ('12:00', false, 'Covering the evening')],
      );
      expect((await owner.week(today, branchId: 2)).people.map((each) => each.person.name), [
        'Demo Owner',
        'Sara Alemu',
      ]);

      final accountant = await as(FakeFrontDesk.accountantPhone);
      final theirs = (await accountant.week(inDays(4))).people.firstWhere((each) => each.person.id == 6);
      expect((theirs.timeOff.single.kind, theirs.timeOff.single.reason), (null, null));
      expect((await owner.week(inDays(4))).people[4].timeOff.single.kind, LeaveKind.annual);
      await expectLater(accountant.usualWeek(2), throwsA(isA<ForbiddenFailure>()));
      await expectLater((await as(FakeFrontDesk.twoGymsPhone)).week(today), throwsA(isA<ForbiddenFailure>()));
    });

    test('a week set changes the days to come, but not those gone by or changed by hand', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      final before = await owner.usualWeek(2);
      expect(before, hasLength(6));
      await owner.setUsualWeek(2, [
        for (var weekday = 1; weekday <= 6; weekday++)
          (weekday: weekday, branchId: 1, startsAt: '22:00', endsAt: '06:00'),
      ]);
      final receptionist = await person(owner, 2, today);
      expect(hoursOn(receptionist, inDays(-1)), ['08:00-16:00']);
      expect(hoursOn(receptionist, today), ['08:00-16:00', '22:00-06:00']);
      expect(hoursOn(receptionist, inDays(1)), ['22:00-06:00']);
      expect(hoursOn(receptionist, inDays(2)), ['12:00-20:00'], reason: 'changed by hand');
      expect(receptionist.shiftsOn(inDays(1)).single.minutes, 480);

      await expectLater(
        owner.setUsualWeek(2, [
          (weekday: 1, branchId: 1, startsAt: '08:00', endsAt: '16:00'),
          (weekday: 1, branchId: 1, startsAt: '15:00', endsAt: '20:00'),
        ]),
        refused('hours', 'Two of these hours overlap.'),
      );
      await expectLater(
        owner.setUsualWeek(2, [(weekday: 1, branchId: 2, startsAt: '08:00', endsAt: '16:00')]),
        refused('hours', 'Choose a branch this person works at.'),
      );
      await expectLater(
        owner.setUsualWeek(4, []),
        refused('staff_id', "A trainer's shifts follow their Trainer hours and time off. Change them there."),
      );
    });

    test('a day changed differs from the week until it is undone', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      final tomorrow = inDays(1);
      await owner.setDay(2, tomorrow, [
        (branchId: 1, startsAt: '08:00', endsAt: '12:00'),
        (branchId: 1, startsAt: '16:00', endsAt: '20:00'),
      ], note: 'Split');
      var receptionist = await person(owner, 2, tomorrow);
      expect(hoursOn(receptionist, tomorrow), ['08:00-12:00', '16:00-20:00']);
      final mine = (await desk(
        fake: fake,
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(shiftsRepositoryProvider);
      expect((await mine.mine(from: tomorrow, to: tomorrow)).map((shift) => (shift.changed, shift.note)), [
        (true, 'Split'),
        (true, 'Split'),
      ]);

      await owner.undo(receptionist.shiftsOn(tomorrow).first.id);
      receptionist = await person(owner, 2, tomorrow);
      expect(hoursOn(receptionist, tomorrow), ['08:00-16:00']);
      await expectLater(
        owner.undo(receptionist.shiftsOn(tomorrow).single.id),
        refused('shift', 'This day follows the week already.'),
      );

      await owner.setDay(2, tomorrow, []);
      expect(hoursOn(await person(owner, 2, tomorrow), tomorrow), isEmpty);
      await expectLater(
        owner.setDay(2, inDays(28), []),
        refused('day', startsWith('Days can be changed up to 4 weeks')),
      );
      await expectLater(
        owner.setDay(6, inDays(3), [(branchId: 1, startsAt: '08:00', endsAt: '12:00')]),
        refused('day', 'This person has time off that day. Remove it first.'),
      );
      await expectLater(
        owner.setDay(2, today, [(branchId: 1, startsAt: '15:00', endsAt: '20:00')]),
        refused('shifts', 'This person already has a shift at that time.'),
      );
    });

    test('a missed shift taken off the rota no longer counts, until it is put back', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      Future<MonthHours> hours() async => (await owner.hours(today)).firstWhere((each) => each.person.id == 2).hours;
      final missedDay = inDays(-6);
      final missed = (await person(owner, 2, missedDay)).shiftsOn(missedDay).single;
      expect(missed.state, ShiftState.missed);
      expect((await hours()).missed, 1);

      await owner.takeOff(missed.id, note: 'The branch had no power');
      final off = (await person(owner, 2, missedDay)).shiftsOn(missedDay).single;
      expect((off.state, off.note), (ShiftState.off, 'The branch had no power'));
      expect(((await hours()).missed, (await hours()).shifts), (0, 10));
      await expectLater(owner.takeOff(missed.id), refused('shift', 'This shift is already off the rota.'));

      await owner.undo(missed.id);
      expect((await hours()).missed, 1);
    });

    test('days off take the shifts away and give them back', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      final container = await desk(fake: fake);
      Future<LeaveBalance> balance() async => (await container.read(requestsRepositoryProvider).everyonesLeave()).people
          .firstWhere((each) => each.person.id == 2)
          .balance;
      final taken = (await balance()).sick;
      await owner.addTimeOff(2, kind: LeaveKind.sick, startsOn: inDays(-6), endsOn: inDays(1), reason: 'Flu');
      var receptionist = await person(owner, 2, today);
      expect(hoursOn(receptionist, today), isEmpty);
      expect(hoursOn(receptionist, inDays(1)), isEmpty);
      expect((receptionist.timeOff.single.kind, receptionist.timeOff.single.reason), (LeaveKind.sick, 'Flu'));
      expect((await balance()).sick, taken + 7, reason: 'the Sunday is no day of theirs');

      await owner.removeTimeOff(receptionist.timeOff.single.id);
      receptionist = await person(owner, 2, today);
      expect(hoursOn(receptionist, today), ['08:00-16:00']);
      expect(hoursOn(receptionist, inDays(1)), ['08:00-16:00']);
      expect((await balance()).sick, taken);
      await expectLater(
        owner.addTimeOff(2, kind: LeaveKind.other, startsOn: inDays(-32), endsOn: today),
        refused('starts_on', 'Time off can be recorded up to 31 days back.'),
      );
    });

    test('times are found, corrected, recorded and removed, and keep what they were', () async {
      final owner = await as(FakeFrontDesk.staffPhone);
      TimesQuery query(TimesFilter filter, {int? staffId}) =>
          (filter: filter, staffId: staffId, branchId: null, month: today);
      final toCheck = (await owner.times(query(TimesFilter.toCheck))).items;
      expect(
        [for (final time in toCheck) (time.staff.name, time.isEndUnknown)],
        [('Sara Alemu', true), ('Demo Receptionist', false)],
      );
      expect(toCheck.first.shift, isNull);
      expect((await owner.times(query(TimesFilter.stillIn))).items.map((time) => time.staff.name), [
        'Sara Alemu',
        'Dawit Tesfaye',
      ]);
      expect((await owner.times(query(TimesFilter.removed))).items.single.changes.single.reason, 'Tried the screen');
      final byHand = (await owner.times(query(TimesFilter.byHand))).items;
      expect([for (final time in byHand) (time.isCorrected, time.recordedBy)], [(false, 'Demo Owner'), (true, null)]);

      final forgotten = toCheck.last;
      final left = forgotten.inAt.add(const Duration(hours: 7));
      await owner.correctTime(forgotten.id, inAt: forgotten.inAt, outAt: left, reason: 'Asked them');
      expect((await owner.times(query(TimesFilter.toCheck))).items, hasLength(1));
      final corrected = (await owner.times(query(TimesFilter.byHand))).items
          .firstWhere((each) => each.id == forgotten.id);
      expect(
        (corrected.minutes, corrected.changes.single.wasOutAt, corrected.changes.single.outAt),
        (420, forgotten.outAt, left),
      );

      // The receptionist forgot to clock in this morning.
      final came = DateTime(testNow.year, testNow.month, testNow.day, 8, 5);
      Future<void> record({DateTime? outAt, DateTime? inAt}) =>
          owner.recordTime(staffId: 2, branchId: 1, inAt: inAt ?? came, outAt: outAt, reason: 'Forgot');
      await expectLater(
        record(outAt: testNow.add(const Duration(minutes: 1))),
        refused('clocked_out_at', "This time hasn't come yet."),
      );
      await expectLater(record(outAt: came), refused('clocked_out_at', "They can't have gone before they came."));
      await record();
      expect((await person(owner, 2, today)).shiftsOn(today).single.state, ShiftState.inside);
      await expectLater(
        record(inAt: came.add(const Duration(minutes: 5))),
        refused('clocked_in_at', 'This person is already clocked in for part of that time.'),
      );

      final recorded = (await owner.times(query(TimesFilter.stillIn, staffId: 2))).items.single;
      expect((recorded.recordedBy, recorded.isCorrected), ('Demo Owner', false));
      await owner.removeTime(recorded.id, reason: 'It was Liya');
      expect((await person(owner, 2, today)).shiftsOn(today).single.state, ShiftState.late);
      await expectLater(
        owner.correctTime(recorded.id, inAt: came, outAt: null, reason: 'Again'),
        refused('clock_in', 'This clock-in was removed.'),
      );
    });

    test('everyone\'s hours add up as their own do', () async {
      final everyones = await (await as(FakeFrontDesk.staffPhone)).hours(today);
      final own = await (await desk(
        fake: fake,
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(shiftsRepositoryProvider).hours(today);
      final receptionist = everyones.firstWhere((each) => each.person.id == 2).hours;
      expect(
        (receptionist.shifts, receptionist.workedMinutes, receptionist.missed, receptionist.toCheck),
        (own.shifts, own.workedMinutes, own.missed, own.toCheck),
      );
      final sara = everyones.firstWhere((each) => each.person.id == 5).hours;
      expect((sara.shifts, sara.toCheck), (0, 1));
    });

    test('a gym finishing with shifts corrects what has passed, and plans nothing', () async {
      fake.features = {'shifts': 'finishing'};
      final owner = await as(FakeFrontDesk.staffPhone);
      final notIncluded = throwsA(isA<ForbiddenFailure>().having((failure) => failure.code, 'code', 'NOT_IN_PACKAGE'));
      await expectLater(owner.usualWeek(2), notIncluded);
      await expectLater(owner.setUsualWeek(2, []), notIncluded);
      await expectLater(owner.setDay(2, inDays(1), []), notIncluded);
      await expectLater(owner.addTimeOff(2, kind: LeaveKind.sick, startsOn: today, endsOn: today), notIncluded);
      await expectLater(owner.removeTimeOff(70), notIncluded);
      await expectLater(
        owner.recordTime(staffId: 2, branchId: 1, inAt: testNow, outAt: null, reason: 'Forgot'),
        notIncluded,
      );
      final receptionist = await person(owner, 2, today);
      await expectLater(owner.takeOff(receptionist.shiftsOn(inDays(1)).single.id), throwsA(isA<ForbiddenFailure>()));
      await owner.takeOff(receptionist.shiftsOn(today).single.id);
      final time = (await owner.times((filter: TimesFilter.toCheck, staffId: 2, branchId: null, month: null)))
          .items
          .first;
      await owner.removeTime(time.id, reason: 'Twice');
    });
  });
}
