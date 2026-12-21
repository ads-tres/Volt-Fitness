import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/classes/data/classes_json.dart';
import 'package:gym_mobile/features/classes/data/classes_repository.dart';
import 'package:gym_mobile/features/classes/domain/classes.dart';
import 'package:gym_mobile/features/home/data/member_json.dart';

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
