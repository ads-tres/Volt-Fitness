import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/cash/data/cash_counts_repository.dart';
import 'package:gym_mobile/staff/features/member/data/member_profile_repository.dart';
import 'package:gym_mobile/staff/features/memberships/data/desk_memberships_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';
import 'package:gym_mobile/staff/features/plans/data/desk_plans_repository.dart';

import '../support/test_doubles.dart';

/// Changing a member's plan partway through, as the staff API describes it
/// (the gym platform's ADR 0078). In the fake, on 14 October: Monthly (plan
/// 2), 3 months (3) and 10 visits (4).
void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
  Money etb(int birr) => Money(birr * 100, 'ETB');

  Map<String, Object?> quoteOf({Map<String, Object?> extra = const {}}) => {
    'membership_id': 7,
    'plan': {'id': 3, 'name': '3 Months'},
    'starts_on': '2026-03-19',
    'ends_on': '2026-06-16',
    'list_price': money(650000),
    'price': money(585000),
    'unused': {'days': 30, 'days_left': 12, 'visits': null, 'visits_left': null, 'value': money(100000)},
    'credit': money(100000),
    'to_pay': money(485000),
    'left_to_refund': money(0),
    'still_owed': money(0),
    'can_make': true,
    'memberships_moved': 0,
    'places_cancelled': [
      {
        'class_id': 5,
        'class_type': {'id': 1, 'name': 'Yoga'},
        'branch': {'id': 1, 'name': 'Bole'},
        'starts_at': '2026-03-21T18:00:00+03:00',
      },
    ],
    ...extra,
  };

  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    String phone = FakeFrontDesk.staffPhone,
    String role = 'owner',
  }) async {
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
      gyms: [DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: role, worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field], field, [message]));

  test('reads what a change comes to', () {
    final quote = planChangeQuoteFromJson(quoteOf());
    expect(
      (quote.planName, quote.startsOn, quote.endsOn),
      ('3 Months', const LocalDate(2026, 3, 19), const LocalDate(2026, 6, 16)),
    );
    expect((quote.unusedDays, quote.unusedDaysLeft, quote.visits, quote.unusedValue), (30, 12, null, etb(1000)));
    expect(
      (quote.price, quote.credit, quote.toPay, quote.toGiveBack, quote.stillOwed),
      (etb(5850), etb(1000), etb(4850), etb(0), etb(0)),
    );
    expect((quote.mayMake, quote.membershipsMoved), (true, 0));
    final place = quote.placesLost.single;
    expect(
      (place.className, place.branchName, place.startsAt.date, place.startsAt.hour),
      ('Yoga', 'Bole', const LocalDate(2026, 3, 21), 18),
    );

    final pack = planChangeQuoteFromJson(
      quoteOf(
        extra: {
          'unused': {'days': 60, 'days_left': 40, 'visits': 10, 'visits_left': 3, 'value': money(36000)},
          'can_make': false,
          'places_cancelled': <Object?>[],
        },
      ),
    );
    expect((pack.visits, pack.visitsLeft, pack.mayMake), (10, 3, false));
  });

  test('reads a membership changed to another, and one that was only cancelled', () {
    Map<String, Object?> membership(Map<String, Object?> extra) => {
      'id': 7,
      'plan': {'id': 2, 'name': 'Monthly'},
      'status': 'cancelled',
      'starts_on': '2026-03-01',
      'ends_on': '2026-03-18',
      'left_to_refund': money(70000),
      ...extra,
    };
    final changed = deskMembershipFromJson(
      membership({
        'changed_to': {
          'id': 8,
          'plan': {'id': 3, 'name': 'Day pass'},
          'starts_on': '2026-03-19',
          'ends_on': '2026-03-19',
        },
        'unused_value': money(100000),
      }),
      any: true,
    )!;
    expect(
      (changed.planId, changed.changedToPlan, changed.unusedValue, changed.leftToGiveBack),
      (2, 'Day pass', etb(1000), etb(700)),
    );
    expect(deskMembershipFromJson(membership({'changed_to': null}), any: true)!.leftToGiveBack, isNull);
  });

  test('asks, changes and gives back as the API takes them', () async {
    final adapter = StubAdapter(
      (request) => switch ((request.method, request.path.split('/').last)) {
        ('GET', _) => jsonResponse(200, {'data': quoteOf()}),
        (_, 'refunds') => jsonResponse(201, {
          'data': {'id': 9, 'receipt_number': 'R-000009', 'amount': money(70000)},
        }),
        _ => jsonResponse(201, {
          'data': {
            'id': 8,
            'plan': {'id': 3, 'name': '3 Months'},
            'starts_on': '2026-03-19',
            'ends_on': '2026-06-16',
            'price': money(585000),
            'balance_due': money(485000),
          },
        }),
      },
    );
    final memberships = (await desk(adapter: adapter)).read(deskMembershipsRepositoryProvider);
    await memberships.quoteChange(7, 3, promoCode: ' new10 ', discount: '', discountReason: '');
    final sold = await memberships.changePlan(7, 3, discount: '500', discountReason: ' Loyal ');
    expect((sold.id, sold.balanceDue), (8, etb(4850)));
    final given = await memberships.giveBack(
      7,
      amount: etb(700),
      method: DeskPaymentMethod.cash,
      reference: 'left over',
    );
    expect((given.receiptNumber, given.amount), ('R-000009', etb(700)));
    await memberships.giveBack(7, amount: etb(700), method: DeskPaymentMethod.telebirr, reference: ' TB1 ');

    expect(adapter.requests.first.path, '/organizations/demo-gym/memberships/7/plan-change');
    expect(adapter.requests.first.queryParameters, {'plan_id': 3, 'promo_code': 'new10'});
    expect(adapter.requests.skip(1).map((request) => request.data), [
      {'plan_id': 3, 'discount': '500', 'discount_reason': 'Loyal'},
      {'amount': '700.00', 'method': 'cash', 'branch_id': 1},
      {'amount': '700.00', 'method': 'telebirr', 'reference': 'TB1', 'branch_id': 1},
    ]);
  });

  group('the fake', () {
    test('moves what Hana paid and didn\'t use to the new plan, and shows both', () async {
      final container = await desk(phone: FakeFrontDesk.twoGymsPhone, role: 'receptionist');
      final memberships = container.read(deskMembershipsRepositoryProvider);
      final quote = await memberships.quoteChange(103, 3);
      // 34 days, three of them frozen next week; today isn't used.
      expect((quote.unusedDays, quote.unusedDaysLeft, quote.unusedValue), (31, 19, etb(919)));
      expect((quote.credit, quote.toPay, quote.toGiveBack, quote.mayMake), (etb(919), etb(3081), etb(0), true));
      expect((await memberships.memberships(3)).single.changedToPlan, isNull, reason: 'asking changes nothing');

      final sold = await memberships.changePlan(103, 3);
      expect(
        (sold.planName, sold.startsOn, sold.endsOn, sold.balanceDue),
        ('3 months', const LocalDate(2026, 10, 14), const LocalDate(2027, 1, 13), etb(3081)),
      );
      final [now, before] = await memberships.history(3);
      expect((now.changedFromPlan, now.status), ('Monthly', 'active'));
      expect(
        (before.changedToPlan, before.status, before.endsOn),
        ('3 months', 'expired', const LocalDate(2026, 10, 13)),
      );
      expect(
        (before.unusedValue, before.balanceDue, before.leftToGiveBack, before.freezes.length),
        (etb(919), etb(0), etb(0), 0),
      );

      final receipts = (await container.read(memberProfileRepositoryProvider).payments(3)).items.take(2).toList();
      expect(receipts.map((receipt) => (receipt.method, receipt.isRefund, receipt.paidFor, receipt.amount)), [
        ('plan_change', false, '3 months', etb(919)),
        ('plan_change', true, 'Monthly', etb(919)),
      ]);
    });

    test('someone who paid less than they used still owes that on the old plan', () async {
      final container = await desk();
      final memberships = container.read(deskMembershipsRepositoryProvider);
      final quote = await memberships.quoteChange(101, 3);
      expect((quote.credit, quote.toPay, quote.stillOwed), (etb(0), etb(4000), etb(81)));
      await memberships.changePlan(101, 3);
      final owing = await container.read(deskPaymentsRepositoryProvider).owing(1);
      expect(owing.map((due) => (due.name, due.balanceDue)), [('3 months', etb(4000)), ('Monthly', etb(81))]);
    });

    test('money to give back needs an owner, comes off the drawer in cash, and no more than is left', () async {
      final reception = (await desk(
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(deskMembershipsRepositoryProvider);
      final quote = await reception.quoteChange(104, 2);
      expect(
        (quote.unusedValue, quote.credit, quote.toPay, quote.toGiveBack),
        (etb(2109), etb(1500), etb(0), etb(609)),
      );
      expect(quote.mayMake, isFalse);
      await expectLater(
        reception.changePlan(104, 2),
        refused('plan_id', 'This change leaves 609.00 ETB to give back, so an owner or manager has to make it.'),
      );

      final container = await desk();
      final memberships = container.read(deskMembershipsRepositoryProvider);
      Future<Money> drawer() async => (await container.read(cashCountsRepositoryProvider).expected())
          .firstWhere((drawer) => drawer.branchId == 1)
          .expected;
      await memberships.changePlan(104, 2);
      await expectLater(
        memberships.giveBack(104, amount: etb(610), method: DeskPaymentMethod.cash),
        refused('amount', 'Only 609.00 ETB is left to refund on this membership.'),
      );
      expect(await drawer(), etb(2500));
      await memberships.giveBack(104, amount: etb(600), method: DeskPaymentMethod.cash);
      expect(await drawer(), etb(1900));
      expect((await memberships.history(4)).last.leftToGiveBack, etb(9));
    });

    test('booked classes the new plan leaves out go, but for those a class pass covers', () async {
      final memberships = (await desk()).read(deskMembershipsRepositoryProvider);
      final lost = (await memberships.quoteChange(104, 2)).placesLost;
      // Spinning today and for two weeks, the first three on Meron's pass.
      expect(
        (lost.length, lost.first.className, lost.first.startsAt.date),
        (12, 'Spinning', const LocalDate(2026, 10, 17)),
      );
      expect((await memberships.quoteChange(103, 3)).placesLost, isEmpty);
    });

    test('a plan still to come moves to follow the new one', () async {
      final container = await desk();
      final memberships = container.read(deskMembershipsRepositoryProvider);
      await container.read(deskPlansRepositoryProvider).sell(3, 2);
      expect((await memberships.quoteChange(103, 3)).membershipsMoved, 1);
      await memberships.changePlan(103, 3);
      final next = (await memberships.memberships(3)).firstWhere((membership) => membership.status == 'upcoming');
      expect(next.startsOn, const LocalDate(2027, 1, 14));
    });

    test('refuses the same plan, one that ended, and whoever doesn\'t sell', () async {
      final memberships = (await desk()).read(deskMembershipsRepositoryProvider);
      await expectLater(
        memberships.quoteChange(103, 2),
        refused('plan_id', 'The member is already on this plan. Renew it instead.'),
      );
      await expectLater(memberships.quoteChange(102, 3), refused('membership', 'This membership has already ended.'));
      await expectLater(
        memberships.quoteChange(103, 3, promoCode: 'NOPE'),
        refused('promo_code', "This promo code doesn't exist. Check how it is spelled."),
      );
      final accountant = (await desk(
        phone: FakeFrontDesk.accountantPhone,
        role: 'accountant',
      )).read(deskMembershipsRepositoryProvider);
      await expectLater(accountant.quoteChange(103, 3), throwsA(isA<ForbiddenFailure>()));
    });
  });
}
