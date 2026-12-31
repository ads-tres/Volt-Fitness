import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/class_passes/data/desk_class_passes_repository.dart';
import 'package:gym_mobile/staff/features/class_passes/domain/desk_class_pass.dart';
import 'package:gym_mobile/staff/features/classes/data/desk_classes_repository.dart';
import 'package:gym_mobile/staff/features/classes/domain/desk_class.dart';

import '../support/test_doubles.dart';

/// Group classes and class passes at the desk, as the staff API describes
/// them (the gym platform's ADR 0055 and 0057).
void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

  Map<String, Object?> classOf({int id = 7, Map<String, Object?> extra = const {}}) => {
    'id': id,
    'class_type': {'id': 3, 'name': 'Spinning'},
    'branch': {'id': 1, 'name': 'Main Branch'},
    'trainer': {'id': 4, 'name': 'Dawit Tesfaye'},
    'starts_at': '2026-10-14T18:00:00+03:00',
    'minutes': 45,
    'capacity': 2,
    'booked': 2,
    'waiting': 1,
    'room': 'Bike room',
    'class_schedule_id': 9,
    'cancelled': null,
    ...extra,
  };

  Map<String, Object?> booking(int id, int memberId, String status, {bool inTheApp = false}) => {
    'id': id,
    'member': {'id': memberId, 'full_name': 'Member $memberId', 'phone': '+25191100000$memberId'},
    'status': status,
    'in_the_app': inTheApp,
  };

  Map<String, Object?> passOf({Map<String, Object?> extra = const {}}) => {
    'id': 51,
    'member': {'id': 4, 'full_name': 'Meron Bekele', 'phone': '+251944567890'},
    'pass_type': {'id': 2, 'name': '10 Spinning'},
    'covers_every_class': false,
    'class_types': [
      {'id': 3, 'name': 'Spinning'},
    ],
    'branch': {'id': 1, 'code': 'MAIN', 'name': 'Main Branch'},
    'status': 'active',
    'starts_on': '2026-10-04',
    'ends_on': '2026-12-02',
    'classes': {'count': 10, 'used': 2, 'booked': 1, 'left_to_book': 7},
    'sold_in_app': false,
    'price': money(162000),
    'list_price': money(180000),
    'discount_reason': 'Promo code VOLT10',
    'amount_paid': money(100000),
    'balance_due': money(62000),
    'cancelled': null,
    ...extra,
  };

  Future<ProviderContainer> desk({StubAdapter? adapter, String phone = FakeFrontDesk.staffPhone}) async {
    final container = ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: FakeFrontDesk(latency: Duration.zero, now: () => testNow),
      ),
    );
    if (adapter != null) container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: adapter == null ? 'fake-desk-token:$phone' : '9|desk',
      name: 'Demo',
      gyms: [const DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: 'owner', worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field], field, [message]));

  test('reads a class: its time as the gym wrote it, who is booked, and who waits in line', () {
    final groupClass = deskClassFromJson(
      classOf(
        extra: {
          'bookings': [
            booking(1, 1, 'attended', inTheApp: true),
            booking(2, 2, 'no_show'),
            booking(3, 3, 'waiting'),
            booking(4, 4, 'moved'),
          ],
        },
      ),
    );
    expect((groupClass.name, groupClass.typeId, groupClass.trainerName), ('Spinning', 3, 'Dawit Tesfaye'));
    expect((groupClass.startsAt.date, groupClass.startsAt.hour), (LocalDate(2026, 10, 14), 18));
    expect((groupClass.isFull, groupClass.cancelled), (true, false));
    expect(groupClass.taken.map((place) => place.id), [1, 2, 4], reason: 'an unknown status is still shown');
    expect(groupClass.waitingList.single.memberName, 'Member 3');
    expect((groupClass.placeOf(1)!.inTheApp, groupClass.placeOf(9)), (true, null));
    // 18:00 in Addis Ababa, wherever the phone thinks it is.
    expect(groupClass.hasStarted(DateTime.utc(2026, 10, 14, 14, 59)), isFalse);
    expect(groupClass.hasStarted(DateTime.utc(2026, 10, 14, 15)), isTrue);

    final cancelled = deskClassFromJson(
      classOf(
        extra: {
          'trainer': null,
          'room': ' ',
          'cancelled': {'at': '2026-10-13T00:00:00Z', 'reason': 'Dawit is ill.'},
        },
      ),
    );
    expect((cancelled.trainerName, cancelled.room), (null, null));
    expect((cancelled.cancelled, cancelled.cancelReason), (true, 'Dawit is ill.'));
  });

  test('a day\'s classes come from every page, at the desk\'s branch', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': [classOf(id: request.queryParameters['page'] as int)],
        'meta': {'current_page': request.queryParameters['page'], 'last_page': 2, 'total': 2},
      }),
    );
    final classes = (await desk(adapter: adapter)).read(deskClassesRepositoryProvider);
    expect((await classes.onDay(LocalDate(2026, 10, 14))).map((each) => each.id), [1, 2]);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.last.path, '/organizations/demo-gym/group-classes');
    expect(adapter.requests.last.queryParameters, {
      'from': '2026-10-14',
      'to': '2026-10-14',
      'branch_id': 1,
      'page': 2,
    });
  });

  test('books, gives up, marks and cancels as the API reads them', () async {
    final adapter = StubAdapter((_) => jsonResponse(200, {'data': classOf()}));
    final classes = (await desk(adapter: adapter)).read(deskClassesRepositoryProvider);
    Future<(String, Object?)> sent(Future<DeskClass> Function() call) async {
      await call();
      return (adapter.requests.last.path.replaceFirst('/organizations/demo-gym', ''), adapter.requests.last.data);
    }

    final booked = await sent(() => classes.book(7, 4));
    expect(booked.$1, '/group-classes/7/bookings');
    expect(booked.$2, {'member_id': 4});
    final givenUp = await sent(() => classes.giveUp(31, chargeFee: false));
    expect(givenUp.$1, '/class-bookings/31/cancel');
    expect(givenUp.$2, {'charge_fee': false});
    final came = await sent(() => classes.mark(31, came: true));
    expect(came.$1, '/class-bookings/31/mark');
    expect(came.$2, {'status': 'attended'});
    expect((await sent(() => classes.mark(31, came: false))).$2, {'status': 'no_show'});
    expect((await sent(() => classes.markRestNoShow(7))).$1, '/group-classes/7/mark-rest-no-show');
    final cancelled = await sent(() => classes.cancel(7, reason: ' Dawit is ill. '));
    expect(cancelled.$1, '/group-classes/7/cancel');
    expect(cancelled.$2, {'reason': 'Dawit is ill.'});
  });

  test('reads a class pass, and sells one with a promo code or a discount', () async {
    final pass = deskClassPassFromJson(passOf());
    expect((pass.classesCount, pass.classesUsed, pass.classesBooked, pass.classesLeftToBook), (10, 2, 1, 7));
    expect(
      (pass.status, pass.coversEveryClass, pass.classNames.single),
      (DeskClassPassStatus.active, false, 'Spinning'),
    );
    expect((pass.endsOn, pass.balanceDue), (LocalDate(2026, 12, 2), const Money(62000, 'ETB')));
    expect(deskClassPassFromJson(passOf(extra: {'status': 'lent'})).status, DeskClassPassStatus.unknown);

    final adapter = StubAdapter(
      (request) => request.method == 'GET'
          ? jsonResponse(200, {
              'data': [
                {
                  'id': 3,
                  'name': '10 Spinning',
                  'description': null,
                  'classes_count': 10,
                  'valid_days': 60,
                  'price': money(180000),
                  'covers_every_class': false,
                  'class_types': [
                    {'id': 3, 'name': 'Spinning'},
                  ],
                  'branch_ids': [1],
                },
              ],
            })
          : jsonResponse(201, {'data': passOf()}),
    );
    final passes = (await desk(adapter: adapter)).read(deskClassPassesRepositoryProvider);
    final type = (await passes.onSale()).single;
    expect(adapter.requests.last.queryParameters, {'branch_id': 1});
    expect((type.classesCount, type.validDays, type.covers(3), type.covers(1)), (10, 60, true, false));

    await passes.sell(4, 3, promoCode: ' VOLT10 ', discount: ' ');
    expect(adapter.requests.last.path, '/organizations/demo-gym/class-passes');
    expect(adapter.requests.last.data, {
      'member_id': 4,
      'class_pass_type_id': 3,
      'branch_id': 1,
      'promo_code': 'VOLT10',
    });
    await passes.sell(4, 3, discount: '10%', discountReason: ' A friend ');
    expect(adapter.requests.last.data, {
      'member_id': 4,
      'class_pass_type_id': 3,
      'branch_id': 1,
      'discount': '10%',
      'discount_reason': 'A friend',
    });
    await passes.cancel(51, reason: ' Moved away ');
    expect(adapter.requests.last.path, '/organizations/demo-gym/class-passes/51/cancel');
    expect(adapter.requests.last.data, {'reason': 'Moved away'});
  });

  group('the fake keeps the API\'s rules:', () {
    Future<DeskClass> named(DeskClassesRepository classes, String name) async =>
        classes.read((await classes.onDay(LocalDate(2026, 10, 14))).firstWhere((each) => each.name == name).id);

    test('a pass books what a plan doesn\'t include, until its classes run out', () async {
      final container = await desk();
      final classes = container.read(deskClassesRepositoryProvider);
      final passes = container.read(deskClassPassesRepositoryProvider);
      final spinning = await named(classes, 'Spinning');
      // Abebe's Monthly plan has no Spinning.
      await expectLater(
        classes.book(spinning.id, 1),
        refused('member_id', 'No valid membership or class pass that day includes this class at this branch.'),
      );
      await passes.sell(1, 1);
      expect((await classes.book(spinning.id, 1)).placeOf(1)!.status, DeskPlaceStatus.booked);
      final dropIn = (await passes.of(1)).single;
      expect((dropIn.classesBooked, dropIn.classesLeftToBook), (1, 0));

      final tomorrow = (await classes.onDay(LocalDate(2026, 10, 15))).firstWhere((each) => each.name == 'Spinning');
      await expectLater(
        classes.book(tomorrow.id, 1),
        refused(
          'member_id',
          "No class is left on the member's class pass. Sell another, or cancel a place booked with it.",
        ),
      );
      // Giving the place up gives the class back.
      await classes.giveUp((await classes.read(spinning.id)).placeOf(1)!.id, chargeFee: false);
      expect((await passes.of(1)).single.classesLeftToBook, 1);
    });

    test('a full class has a waiting list, and a place given up goes to the first in line', () async {
      final classes = (await desk()).read(deskClassesRepositoryProvider);
      final zumba = await named(classes, 'Zumba');
      expect((zumba.isFull, zumba.waitingList.single.memberName), (true, 'Meron Bekele'));
      final after = await classes.giveUp(zumba.placeOf(1)!.id, chargeFee: false);
      expect(after.placeOf(1), isNull);
      expect(after.placeOf(4)!.status, DeskPlaceStatus.booked);
      expect((await classes.book(zumba.id, 1)).placeOf(1)!.status, DeskPlaceStatus.waiting);
    });

    test('nobody is marked before a class starts, nor given up or cancelled after', () async {
      final classes = (await desk()).read(deskClassesRepositoryProvider);
      final yoga = await named(classes, 'Yoga');
      final zumba = await named(classes, 'Zumba');
      await expectLater(
        classes.mark(zumba.placeOf(1)!.id, came: true),
        refused('group_class', 'Who came can be marked once the class has started.'),
      );
      await expectLater(classes.giveUp(yoga.placeOf(1)!.id, chargeFee: false), refused('group_class', 'This class has already started.'));
      await expectLater(
        classes.cancel(yoga.id, reason: 'Late'),
        refused('group_class', 'This class has already started.'),
      );
    });

    test('accountants only look, and a trainer runs only the classes they teach', () async {
      final accountant = (await desk(phone: FakeFrontDesk.accountantPhone)).read(deskClassesRepositoryProvider);
      final yoga = await named(accountant, 'Yoga');
      await expectLater(accountant.markRestNoShow(yoga.id), throwsA(isA<ForbiddenFailure>()));

      final container = await desk(phone: FakeFrontDesk.trainerPhone);
      final trainer = container.read(deskClassesRepositoryProvider);
      expect((await trainer.onDay(LocalDate(2026, 10, 14))).map((each) => each.name), ['Spinning']);
      await expectLater(trainer.read(yoga.id), throwsA(isA<ForbiddenFailure>()));
      await expectLater(container.read(deskClassPassesRepositoryProvider).of(4), throwsA(isA<ForbiddenFailure>()));
    });
  });
}
