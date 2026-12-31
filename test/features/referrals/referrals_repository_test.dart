import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/discount_text.dart';
import 'package:gym_mobile/features/notifications/domain/app_notification.dart';
import 'package:gym_mobile/features/notifications/presentation/notification_routes.dart';
import 'package:gym_mobile/features/referrals/data/referrals_repository.dart';

import '../../support/test_doubles.dart';

/// Refer a friend, as the members-app contract has it (the gym platform's
/// ADR 0076).
void main() {
  Map<String, Object?> offer({Map<String, Object?> extra = const {}}) => {
    'on': true,
    'code': '7K2QXM',
    'link': 'https://gym.example.com/join/bole-iron-gym?ref=7K2QXM',
    'you_get': {'discount': '300', 'days': 90},
    'friend_gets': {'discount': '10%', 'days': 30},
    'friends': {'sent': 3, 'joined': 2, 'rewarded': 1},
    ...extra,
  };

  test('reads what each side gets, the link and how the friends went, at the selected gym', () async {
    final adapter = StubAdapter((request) => jsonResponse(200, {'data': offer()}));
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final referrals = await container.read(referralsRepositoryProvider).referrals();

    expect(adapter.requests.single.path, '/me/gyms/bole-iron-gym/referrals');
    expect(referrals.isOffered, isTrue);
    expect(referrals.code, '7K2QXM');
    expect(referrals.link, 'https://gym.example.com/join/bole-iron-gym?ref=7K2QXM');
    expect(referrals.youGet, (discount: '300', days: 90));
    expect(referrals.friendGets, (discount: '10%', days: 30));
    expect((referrals.invited, referrals.joined, referrals.earned), (3, 2, 1));
  });

  test('is offered only while it is on and there is a code; one side may get nothing', () {
    final off = referralsFromJson(offer(extra: {'on': false, 'you_get': null, 'friend_gets': null}));
    expect(off.isOffered, isFalse);
    expect(referralsFromJson(offer(extra: {'code': null})).isOffered, isFalse);

    final oneSided = referralsFromJson(offer(extra: {'you_get': null}));
    expect((oneSided.isOffered, oneSided.youGet, oneSided.friendGets?.discount), (true, null, '10%'));
  });

  test('a gym without a sign-up page has no link, and is still offered with the code', () {
    final referrals = referralsFromJson(offer(extra: {'link': null}));
    expect((referrals.link, referrals.isOffered, referrals.code), (null, true, '7K2QXM'));
  });

  test('an answer it cannot read is a failure, not a crash', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': <String, Object?>{'code': 'X'},
      }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    await expectLater(container.read(referralsRepositoryProvider).referrals(), throwsA(isA<Failure>()));
  });

  test('a code given to the member, or earned for a friend, is gym news that opens Payments', () {
    for (final type in ['promo_code_given', 'referral_rewarded']) {
      expect(topicOf(type), NotificationTopic.announcements);
      expect(notificationRoute(type, {'promo_code_id': '9', 'code': 'GIFT-7K2QXM'}), '/payments');
    }
    expect(notificationRoute('announcement', {}), isNull, reason: 'other news still opens in full');
  });

  test('a discount reads as a percentage or as money', () {
    expect(discountText('10%', 'en'), '10%');
    expect(discountText('300', 'en'), '300.00 ETB');
    expect(discountText('1,200.50', 'en'), '1,200.50 ETB');
  });
}
