import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/classes/data/classes_json.dart';
import 'package:gym_mobile/features/classes/data/classes_repository.dart';
import 'package:gym_mobile/features/classes/domain/classes.dart';
import 'package:gym_mobile/features/home/data/member_json.dart';
import 'package:gym_mobile/features/payments/data/billing_json.dart';

import '../../support/test_doubles.dart';

/// A class as the API's MyClassesController describes it.
Map<String, Object?> classOf({int id = 702, Map<String, Object?> extra = const {}}) => {
  'id': id,
  'class_type': {'id': 2, 'name': 'HIIT', 'description': '  '},
  'branch': {'id': 1, 'name': 'Bole'},
  'trainer': 'Dawit Tesfaye',
  'starts_at': '2026-12-22T18:00:00+03:00',
  'minutes': 45,
  'room': 'Studio 1',
  'capacity': 10,
  'cancelled': false,
  ...extra,
};

void main() {
  test('reads a class on the timetable, the member\'s place in it, and what it would use', () {
    final full = groupClassFromJson(
      classOf(
        extra: {
          'places_left': 0,
          'waiting': 3,
          'my_booking': {
            'id': 802,
            'status': 'waiting',
            'booked_with': {'kind': 'plan', 'class_pass': null},
          },
          'can_book': false,
          'why_not': null,
          'books_with': null,
        },
      ),
    );
    expect(full.name, 'HIIT');
    expect(full.description, isNull, reason: 'a blank description is none');
    expect((full.startsAt.date, full.startsAt.hour), (const LocalDate(2026, 12, 22), 18));
    expect(full.isFull, isTrue);
    expect(full.waiting, 3);
    expect(full.myPlace?.status, ClassBookingStatus.waiting);
    expect(full.myPlace?.bookedWith.usesPass, isFalse);

    final boxing = groupClassFromJson(
      classOf(
        id: 706,
        extra: {
          'places_left': 9,
          'waiting': 0,
          'my_booking': null,
          'can_book': true,
          'why_not': null,
          'books_with': {
            'kind': 'class_pass',
            'class_pass': {'id': 51, 'name': '10 classes'},
          },
        },
      ),
    );
    expect(boxing.canBook, isTrue);
    expect(boxing.booksWith?.passName, '10 classes');

    final refused = groupClassFromJson(
      classOf(extra: {'places_left': 4, 'can_book': false, 'why_not': 'This member has another class then.'}),
    );
    expect(refused.canBook, isFalse);
    expect(refused.whyNot, 'This member has another class then.');
  });

  test('a booking still to come is one booked or waiting, for a class still on', () {
    ClassBooking booking(String status, {bool cancelled = false}) => classBookingFromJson({
      'id': 801,
      'status': status,
      'booked_with': {'kind': 'plan', 'class_pass': null},
      'can_cancel': true,
      'class': classOf(extra: {'cancelled': cancelled}),
    });
    expect(booking('booked').isComing, isTrue);
    expect(booking('waiting').isComing, isTrue);
    expect(booking('booked', cancelled: true).isComing, isFalse);
    expect(booking('attended').isComing, isFalse);
    expect(booking('no_show').status, ClassBookingStatus.noShow);
    expect(booking('moved').status, ClassBookingStatus.unknown);
  });

  test('reads until when a place is free to give up, and what it costs later', () {
    Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
    final booking = classBookingFromJson({
      'id': 801,
      'status': 'booked',
      'can_cancel': false,
      'late_cancel_fee': money(5000),
      'no_show_fee': money(10000),
      'cancel_fee_now': money(5000),
      'class': classOf(extra: {'cancel_until': '2026-12-22T16:00:00+03:00'}),
    });
    expect(booking.fees, (lateCancel: const Money(5000, 'ETB'), noShow: const Money(10000, 'ETB')));
    expect(booking.cancelFeeNow, const Money(5000, 'ETB'));
    final groupClass = booking.groupClass!;
    expect(groupClass.cancelUntil?.hour, 16);
    // Free at the very minute, whatever the phone's time zone.
    expect(groupClass.isFreeToCancel(DateTime.utc(2026, 12, 22, 13)), isTrue);
    expect(groupClass.isFreeToCancel(DateTime.utc(2026, 12, 22, 13, 1)), isFalse);
    expect(groupClass.hasStarted(DateTime.utc(2026, 12, 22, 14, 59)), isFalse);
    expect(groupClass.hasStarted(DateTime.utc(2026, 12, 22, 15)), isTrue);
  });

  test('giving a place up sends the fee the member agreed to, and only then', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': {'id': 801, 'status': 'cancelled', 'class': classOf()},
      }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final classes = container.read(classesRepositoryProvider);
    await classes.cancel('801');
    expect(adapter.requests.last.path, endsWith('/class-bookings/801/cancel'));
    expect(adapter.requests.last.data, isNull);
    await classes.cancel('801', fee: const Money(5000, 'ETB'));
    expect(adapter.requests.last.data, {'fee': '50.00'});
  });

  test('a visit pack says how many visits booked classes hold', () {
    final membership = membershipFromJson({
      'id': 9,
      'plan': {'id': 1, 'name': '12 visits'},
      'status': 'active',
      'starts_on': '2026-12-01',
      'ends_on': '2026-12-31',
      'visits_remaining': 7,
      'visits_held': 1,
    });
    expect((membership.visitsRemaining, membership.visitsHeld), (7, 1));
  });

  test('reads a class pass, what it covers, and a link that buys one', () {
    Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
    final pass = classPassFromJson({
      'id': 51,
      'name': '5 classes',
      'status': 'active',
      'classes_count': 5,
      'classes_left': 3,
      'classes_booked': 1,
      'starts_on': '2026-12-13',
      'ends_on': '2027-01-11',
      'covers_every_class': false,
      'class_types': [
        {'id': 5, 'name': 'Boxing'},
        {'id': 3, 'name': 'Spinning'},
      ],
      'branch': {'id': 1, 'name': 'Bole'},
      'price': money(120000),
      'amount_paid': money(60000),
      'balance_due': money(60000),
    });
    expect(pass.status, ClassPassStatus.active);
    expect(pass.leftToBook, 2);
    expect(pass.classTypes, ['Boxing', 'Spinning']);
    expect(pass.owes, isTrue);

    final everyClass = classPassFromJson({
      'id': 48,
      'name': 'Drop-in',
      'status': 'used_up',
      'classes_count': 1,
      'classes_left': 0,
      'starts_on': '2026-11-13',
      'ends_on': '2026-11-19',
      'covers_every_class': true,
      'class_types': <Object>[],
      'branch': {'id': 1, 'name': 'Bole'},
      'balance_due': money(0),
    });
    expect((everyClass.status, everyClass.coversEveryClass, everyClass.owes), (ClassPassStatus.usedUp, true, false));

    final link = paymentAttemptFromJson({
      'id': 77,
      'status': 'pending',
      'amount': money(200000),
      'checkout_url': 'https://checkout.chapa.co/checkout/payment/t',
      'class_pass_id': null,
      'class_pass_type': {'id': 63, 'name': '10 classes'},
    });
    expect((link.forClassPass, link.forTraining, link.forMembership), (true, false, false));
  });

  test('books, gives up and lists places in the gym\'s path', () async {
    final adapter = StubAdapter(
      (request) => switch ((request.method, request.path)) {
        ('GET', '/me/gyms/bole-iron-gym/classes') => jsonResponse(200, {
          'data': [classOf(extra: {'places_left': 2, 'waiting': 0, 'can_book': true})],
        }),
        ('GET', '/me/gyms/bole-iron-gym/class-bookings') => jsonResponse(200, {
          'data': <Object>[],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 0},
        }),
        _ => jsonResponse(request.path.endsWith('/book') ? 201 : 200, {
          'data': {
            'id': 811,
            'status': request.path.endsWith('/book') ? 'booked' : 'cancelled',
            'booked_with': {'kind': 'plan', 'class_pass': null},
            'can_cancel': false,
            'class': classOf(),
          },
        }),
      },
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final repository = container.read(classesRepositoryProvider);

    final timetable = await repository.timetable();
    final booked = await repository.book(timetable.single.id);
    final cancelled = await repository.cancel(booked.id);
    await repository.bookings();

    expect(booked.status, ClassBookingStatus.booked);
    expect(cancelled.status, ClassBookingStatus.cancelled);
    expect(adapter.requests.map((request) => '${request.method} ${request.path}'), [
      'GET /me/gyms/bole-iron-gym/classes',
      'POST /me/gyms/bole-iron-gym/classes/702/book',
      'POST /me/gyms/bole-iron-gym/class-bookings/811/cancel',
      'GET /me/gyms/bole-iron-gym/class-bookings',
    ]);
  });
}
