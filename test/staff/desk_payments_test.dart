import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';

import '../support/test_doubles.dart';

void main() {
  const main = DeskBranch(id: 1, name: 'Main Branch');
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

  Future<DeskPaymentsRepository> desk({
    StubAdapter? adapter,
    String phone = FakeFrontDesk.staffPhone,
    String gym = 'demo-gym',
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
      gyms: [DeskGym(slug: gym, name: gym, role: 'owner', worksAtAllBranches: true)],
    );
    await session.selectBranch(main);
    return container.read(deskPaymentsRepositoryProvider);
  }

  Future<String?> refusal(Future<void> Function() call, String field) async {
    try {
      await call();
    } on ValidationFailure catch (failure) {
      return failure.fieldErrors[field]?.single;
    }
    return null;
  }

  test('at a gym without training, classes, invoices or online payments, the rest owed still loads', () async {
    final adapter = StubAdapter(
      (request) => request.path.endsWith('/memberships')
          ? jsonResponse(200, {
              'data': [
                {
                  'id': 7,
                  'plan': {'id': 2, 'name': 'Monthly'},
                  'starts_on': '2026-10-02',
                  'ends_on': '2026-11-01',
                  'balance_due': money(50000),
                  'cancellation': null,
                },
              ],
            })
          : jsonResponse(403, {'message': "The gym's platform plan doesn't include this.", 'code': 'NOT_IN_PACKAGE'}),
    );
    expect((await (await desk(adapter: adapter)).owing(3)).single.name, 'Monthly');

    final notAllowed = StubAdapter(
      (request) => request.path.endsWith('/invoices')
          ? jsonResponse(403, {'message': 'This action is unauthorized.'})
          : jsonResponse(200, {'data': <Object?>[]}),
    );
    await expectLater((await desk(adapter: notAllowed)).owing(3), throwsA(isA<ForbiddenFailure>()));
  });

  test('reads everything the member owes on, with any open link, overdue invoices first', () async {
    Map<String, Object?> membership(int id, String plan, int due, {Object? cancellation}) => {
      'id': id,
      'plan': {'id': 2, 'name': plan},
      'starts_on': '2026-10-02',
      'ends_on': '2026-11-01',
      'balance_due': money(due),
      'cancellation': cancellation,
      if (id == 7) 'open_payment_link': {'id': 40, 'amount': money(due)},
    };
    Map<String, Object?> invoice(int id, {bool overdue = false}) => {
      'id': id,
      'number': 'INV-$id',
      'due_on': overdue ? '2026-10-06' : null,
      'overdue': overdue,
      'balance_due': money(30000),
      'cancelled': null,
    };
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': switch ((request.path.split('/').last, request.queryParameters['status'])) {
          ('memberships', _) => [
            membership(7, 'Monthly', 50000),
            membership(6, 'Monthly', 0),
            membership(5, 'Yearly', 90000, cancellation: {'cancelled_at': '2026-02-01T00:00:00Z', 'reason': null}),
          ],
          ('training-packs', _) => [
            {
              'id': 601,
              'package': {'id': 1, 'name': '10 sessions'},
              'starts_on': '2026-10-01',
              'ends_on': '2026-11-30',
              'balance_due': money(200000),
              'cancelled': null,
            },
          ],
          ('class-passes', _) => [
            {
              'id': 51,
              'pass_type': {'id': 1, 'name': '5 classes'},
              'starts_on': '2026-10-01',
              'ends_on': '2026-10-31',
              'balance_due': money(60000),
              'cancelled': {'at': '2026-10-02T00:00:00Z', 'reason': 'Moved'},
            },
          ],
          ('invoices', 'open') => [invoice(312)],
          ('invoices', 'part_paid') => [invoice(309, overdue: true)],
          ('payment-links', 'pending') => [
            {
              'id': 41,
              'membership': null,
              'training_pack': {'id': 601, 'package': '10 sessions'},
              'invoice': null,
            },
            {
              'id': 42,
              'training_pack': null,
              'invoice': {'id': 312, 'number': 'INV-312'},
            },
          ],
          final other => throw StateError('$other'),
        },
      }),
    );
    final owing = await (await desk(adapter: adapter)).owing(3);

    expect(adapter.requests.map((request) => request.path.replaceFirst('/organizations/demo-gym', '')).toSet(), {
      '/members/3/memberships',
      '/training-packs',
      '/class-passes',
      '/invoices',
      '/payment-links',
    });
    expect(
      adapter.requests.skip(1).every((request) => request.queryParameters['member_id'] == 3),
      isTrue,
      reason: "never another member's",
    );
    expect(owing.map((due) => (due.kind, due.id, due.name, due.openLinkId)), [
      (DueKind.invoice, 309, 'INV-309', null),
      (DueKind.membership, 7, 'Monthly', 40),
      (DueKind.training, 601, '10 sessions', 41),
      (DueKind.invoice, 312, 'INV-312', 42),
    ]);
    expect(owing.first.overdue, isTrue);
    expect(owing[1].balanceDue, const Money(50000, 'ETB'));
  });

  test('each thing owed is paid, and texted a link, at its own path', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(201, {
        'data': {'id': 9, 'receipt_number': 'R-000042', 'amount': money(10000)},
      }),
    );
    final payments = await desk(adapter: adapter);
    for (final kind in DueKind.values) {
      await payments.record(kind, 7, amount: const Money(10000, 'ETB'), method: DeskPaymentMethod.cash);
      await payments.textNewLink(kind, 7, amount: const Money(10000, 'ETB'));
    }
    expect(adapter.requests.map((request) => request.path.replaceFirst('/organizations/demo-gym', '')), [
      for (final (path, link) in const [
        ('memberships', 'payment-links'),
        ('training-packs', 'payment-link'),
        ('class-passes', 'payment-link'),
        ('invoices', 'payment-link'),
      ]) ...['/$path/7/payments', '/$path/7/$link', '/payment-links/9/sms'],
    ]);
  });

  test('reads what was typed as money', () {
    expect(DeskPaymentsRepository.typedAmount(' 1,000.5 '), const Money(100050, 'ETB'));
    expect(DeskPaymentsRepository.typedAmount('0'), isNull);
    expect(DeskPaymentsRepository.typedAmount('.'), isNull);
  });

  test('sends a payment as the API reads it, at the desk\'s branch', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(201, {
        'data': {'id': 1, 'receipt_number': 'R-000042', 'amount': money(50050)},
      }),
    );
    final payments = await desk(adapter: adapter);

    final cash = await payments.record(DueKind.membership, 7, amount: const Money(50050, 'ETB'), method: DeskPaymentMethod.cash, reference: 'x');
    await payments.record(
      DueKind.membership, 7,
      amount: const Money(100000, 'ETB'),
      method: DeskPaymentMethod.telebirr,
      reference: ' TB123 ',
      paidOn: LocalDate(2026, 10, 13),
    );

    expect(cash.receiptNumber, 'R-000042');
    expect(adapter.requests.first.path, '/organizations/demo-gym/memberships/7/payments');
    expect(adapter.requests.first.data, {'amount': '500.50', 'method': 'cash', 'branch_id': 1});
    expect(adapter.requests.last.data, {
      'amount': '1000.00',
      'method': 'telebirr',
      'reference': 'TB123',
      'branch_id': 1,
      'paid_on': '2026-10-13',
    });
  });

  test('the fake takes what is due, refuses more, and wants a transaction number for transfers', () async {
    final payments = await desk();
    final abebe = (await payments.owing(1)).single;
    expect(abebe.balanceDue, const Money(100000, 'ETB'));

    expect(
      await refusal(() => payments.record(DueKind.membership, abebe.id, amount: const Money(40000, 'ETB'), method: DeskPaymentMethod.telebirr), 'reference'),
      'Enter the transaction number from the payment confirmation.',
    );
    expect(
      await refusal(() => payments.record(DueKind.membership, abebe.id, amount: const Money(100001, 'ETB'), method: DeskPaymentMethod.cash), 'amount'),
      'Only 1,000.00 ETB is still due on this membership.',
    );

    final receipt = await payments.record(DueKind.membership, abebe.id, amount: const Money(40000, 'ETB'), method: DeskPaymentMethod.cash);
    expect(receipt.receiptNumber, 'R-000001');
    expect((await payments.owing(1)).single.balanceDue, const Money(60000, 'ETB'));

    await payments.record(DueKind.membership, abebe.id, amount: const Money(60000, 'ETB'), method: DeskPaymentMethod.cbeBirr, reference: 'FT1');
    expect(await payments.owing(1), isEmpty);
  });

  test('the fake texts a pay link once every few minutes, and only where Chapa is connected', () async {
    final payments = await desk();
    await payments.textNewLink(DueKind.membership, 101, amount: const Money(100000, 'ETB'));
    final linkId = (await payments.owing(1)).single.openLinkId!;

    expect(
      await refusal(() => payments.textNewLink(DueKind.membership, 101, amount: const Money(100000, 'ETB')), 'membership'),
      'This membership already has an open payment link. Cancel it to create a new one.',
    );
    expect(
      await refusal(() => payments.textLink(linkId), 'payment_link'),
      'The link was texted to the member a moment ago. Wait a few minutes before sending it again.',
    );

    final bole = await desk(phone: FakeFrontDesk.twoGymsPhone, gym: 'bole-fitness');
    expect(
      await refusal(() => bole.textNewLink(DueKind.membership, 101, amount: const Money(100000, 'ETB')), 'chapa_account'),
      "Connect the gym's Chapa account first.",
    );
  });
}
