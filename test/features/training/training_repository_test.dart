import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/notifications/presentation/notification_routes.dart';
import 'package:gym_mobile/features/training/data/training_json.dart';
import 'package:gym_mobile/features/training/data/training_repository.dart';
import 'package:gym_mobile/features/training/domain/training.dart';

import '../../support/test_doubles.dart';

Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

/// As the API's MyTrainingPackResource gives one, with its sessions.
final training = {
  'id': 601,
  'package': {'id': 42, 'name': '10 sessions'},
  'trainer': {'id': 31, 'name': 'Dawit Tesfaye'},
  'branch': {'id': 1, 'code': 'BOLE', 'name': 'Bole'},
  'status': 'active',
  'starts_on': '2026-12-11',
  'ends_on': '2027-02-08',
  'sessions': {'count': 10, 'used': 3, 'booked': 2, 'left_to_book': 5},
  'session_lengths': [30, 45, 60, 90, 120],
  'price': money(450000),
  'amount_paid': money(250000),
  'balance_due': money(200000),
  'session_list': [
    {
      'id': 904,
      'training_pack_id': 601,
      'starts_at': '2026-12-23T18:00:00+03:00',
      'minutes': 60,
      'status': 'booked',
      'asked_for_in_the_app': false,
      'can_cancel': true,
    },
  ],
};

void main() {
  test('reads a training, its sessions at the gym\'s time, and what it allows', () {
    final read = trainingFromJson(training);
    expect(read.packageName, '10 sessions');
    expect(read.trainerName, 'Dawit Tesfaye');
    expect(read.branchName, 'Bole');
    expect(read.status, TrainingStatus.active);
    expect((read.sessionsUsed, read.sessionsBooked, read.leftToBook), (3, 2, 5));
    expect(read.canAsk, isTrue);
    expect(read.owes, isTrue);

    final session = read.sessions!.single;
    expect(session.status, TrainingSessionStatus.booked);
    expect(session.canCancel, isTrue);
    // 18:00 at the gym, whatever the phone's time zone.
    expect((session.startsAt.date, session.startsAt.hour, session.startsAt.minute), (const LocalDate(2026, 12, 23), 18, 0));
    expect(session.startsAt.iso, '2026-12-23T18:00:00+03:00');

    final usedUp = trainingFromJson({
      ...training,
      'status': 'used_up',
      'sessions': {'count': 10, 'used': 10, 'booked': 0, 'left_to_book': 0},
      'balance_due': money(0),
    });
    expect(usedUp.canAsk, isFalse);
    expect(usedUp.owes, isFalse);
    expect(trainingFromJson({...training, 'status': 'paused'}).status, TrainingStatus.unknown);
    // The list leaves sessions out.
    expect(trainingFromJson({...training}..remove('session_list')).sessions, isNull);
  });

  test('asks, cancels, pays and buys in the gym\'s path', () async {
    final adapter = StubAdapter(
      (request) => switch ((request.method, request.path)) {
        ('GET', '/me/gyms/bole-iron-gym/training') => jsonResponse(200, {
          'data': [training],
        }),
        ('GET', '/me/gyms/bole-iron-gym/training/601/free-times') => jsonResponse(200, {
          'data': ['2026-12-24T07:00:00+03:00', '2026-12-24T07:30:00+03:00'],
        }),
        ('POST', '/me/gyms/bole-iron-gym/training/601/sessions') ||
        ('POST', '/me/gyms/bole-iron-gym/training-sessions/904/cancel') => jsonResponse(201, {
          'data': (training['session_list']! as List).single,
        }),
        ('GET', '/me/gyms/bole-iron-gym/training-packages') => jsonResponse(200, {
          'can_buy': true,
          'data': [
            {
              'id': 42,
              'name': '10 sessions',
              'description': null,
              'sessions_count': 10,
              'valid_days': 60,
              'price': money(450000),
              'price_per_session': money(45000),
              'price_with_code': null,
              'your_price': money(360000),
              'your_discount': {'source': 'discount_group', 'name': 'Student'},
              'branches': [
                {
                  'id': 1,
                  'name': 'Bole',
                  'trainers': [
                    {'id': 31, 'name': 'Dawit Tesfaye'},
                  ],
                },
              ],
            },
          ],
        }),
        _ => jsonResponse(201, {
          'data': {
            'id': 77,
            'status': 'pending',
            'amount': money(200000),
            'checkout_url': 'https://checkout.chapa.co/checkout/payment/t',
            'training_pack_id': request.path.contains('/training/') ? 601 : null,
            'training_package': request.path.contains('packages') ? {'id': 42, 'name': '10 sessions'} : null,
            'payment': null,
          },
        }),
      },
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final repository = container.read(trainingRepositoryProvider);

    final trainings = await repository.trainings();
    final times = await repository.freeTimes('601', date: const LocalDate(2026, 12, 24), minutes: 60);
    await repository.askForSession('601', startsAt: times.first, minutes: 60);
    await repository.cancelSession('904', fee: const Money(15000, 'ETB'));
    final paying = await repository.pay('601');
    final shop = await repository.shop();
    final buying = await repository.buy('42', branchId: '1', trainerId: '31');

    expect(adapter.requests.map((request) => '${request.method} ${request.path}?${request.uri.query}'), [
      'GET /me/gyms/bole-iron-gym/training?',
      'GET /me/gyms/bole-iron-gym/training/601/free-times?date=2026-12-24&minutes=60',
      'POST /me/gyms/bole-iron-gym/training/601/sessions?',
      'POST /me/gyms/bole-iron-gym/training-sessions/904/cancel?',
      'POST /me/gyms/bole-iron-gym/training/601/payment-link?',
      'GET /me/gyms/bole-iron-gym/training-packages?',
      'POST /me/gyms/bole-iron-gym/training-packages/42/purchase?',
    ]);
    expect(adapter.requests[3].data, {'fee': '150.00'});
    // The time goes back as the API gave it, offset and all.
    expect(adapter.requests[2].data, {'starts_at': '2026-12-24T07:00:00+03:00', 'minutes': 60});
    expect(adapter.requests[6].data, {'branch_id': 1, 'trainer_staff_id': 31});

    expect(trainings.single.id, '601');
    expect(times.map((time) => time.hour), [7, 7]);
    expect(paying.trainingId, '601');
    expect(paying.forTraining, isTrue);
    expect(paying.forMembership, isFalse);
    expect(buying.forTraining, isTrue);
    expect(shop.canBuy, isTrue);
    final package = shop.packages.single;
    expect(package.pays.amountMinor, 360000);
    expect(package.pricing.discountName, 'Student');
    expect(package.branches.single.trainers.single.name, 'Dawit Tesfaye');
  });

  test('training notifications open the training', () {
    expect(
      notificationRoute('training_session_booked', {'training_pack_id': '601', 'training_session_id': '904'}),
      '/membership/training/601',
    );
    expect(notificationRoute('training_running_low', {'training_pack_id': '601'}), '/membership/training/601');
    expect(notificationRoute('training_new_kind', {}), '/membership');
  });
}
