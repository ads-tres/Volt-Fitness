import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/auth/profile.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/fake_backend.dart';
import 'package:gym_mobile/features/classes/data/classes_repository.dart';
import 'package:gym_mobile/features/payments/data/billing_json.dart';
import 'package:gym_mobile/features/payments/data/billing_repository.dart';
import 'package:gym_mobile/features/payments/domain/billing.dart';
import 'package:gym_mobile/features/training/data/training_repository.dart';

import '../../support/test_doubles.dart';

Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

void main() {
  test('buys a plan and pays what is owed through payment links in the gym\'s path', () async {
    final link = {
      'id': 31,
      'status': 'pending',
      'amount': money(250000),
      'checkout_url': 'https://checkout.chapa.co/checkout/payment/abc',
      'return_url': 'https://gym.test/payments/returned',
      'membership_id': null,
      'payment': null,
    };
    final adapter = StubAdapter((_) => jsonResponse(201, {'data': link}));
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final billing = container.read(billingRepositoryProvider);

    final bought = await billing.startPayment(planId: '2');
    await billing.startPayment(invoiceId: '7');
    await billing.check('31');

    expect(adapter.requests.map((request) => '${request.method} ${request.path}'), [
      'POST /me/gyms/bole-iron-gym/plans/2/purchase',
      'POST /me/gyms/bole-iron-gym/memberships/7/payment-link',
      'POST /me/gyms/bole-iron-gym/payment-links/31/check',
    ]);
    expect(bought.id, '31');
    expect(bought.status, PaymentStatus.pending);
    expect(bought.checkoutUrl, 'https://checkout.chapa.co/checkout/payment/abc');
    expect(bought.returnUrl, 'https://gym.test/payments/returned');
  });

  test('pays what is due now of the parts agreed, or all of it, and says neither without parts', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(201, {
        'data': {'id': 31, 'status': 'pending', 'amount': money(130000), 'checkout_url': null, 'payment': null},
      }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final billing = container.read(billingRepositoryProvider);
    await billing.startPayment(invoiceId: '7', pay: PayWhat.dueNow);
    await billing.startPayment(invoiceId: '7', pay: PayWhat.all);
    await billing.startPayment(invoiceId: '7');
    await container.read(trainingRepositoryProvider).pay('605', pay: PayWhat.dueNow);
    await container.read(classesRepositoryProvider).payPass('55', pay: PayWhat.all);
    expect(
      [for (final request in adapter.requests) '${request.path.split('bole-iron-gym').last} ${request.data}'],
      [
        '/memberships/7/payment-link {pay: due_now}',
        '/memberships/7/payment-link {pay: all}',
        '/memberships/7/payment-link null',
        '/training/605/payment-link {pay: due_now}',
        '/class-passes/55/payment-link {pay: all}',
      ],
    );
  });

  test('a paid link points at its receipt; one paid too late is a failure', () async {
    var status = 'paid';
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': {
          'id': 31,
          'status': status,
          'amount': money(250000),
          'checkout_url': null,
          'payment': {'id': 88, 'receipt_number': 'DG-000088', 'paid_on': '2026-10-14'},
        },
      }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));

    final paid = await container.read(billingRepositoryProvider).attempt('31');
    status = 'refund_needed';
    final tooLate = await container.read(billingRepositoryProvider).attempt('31');

    expect((paid.status, paid.invoiceId), (PaymentStatus.succeeded, '88'));
    expect(tooLate.status, PaymentStatus.failed);
  });

  test('reads plans with their length from the dates, and receipts as paid invoices', () async {
    final adapter = StubAdapter(
      (request) => switch (request.path) {
        '/me/gyms/bole-iron-gym/plans' => jsonResponse(200, {
          'data': [
            {
              'id': 2,
              'name': 'Monthly',
              'price': money(250000),
              'duration': {'count': 1, 'unit': 'month'},
              'starts_on': '2026-10-14',
              'ends_on': '2026-11-13',
            },
          ],
        }),
        _ => jsonResponse(200, {
          'data': [
            {
              'id': 88,
              'receipt_number': 'DG-000088',
              'type': 'payment',
              'amount': money(250000),
              'method': 'telebirr',
              'reference': 'FT2629',
              'paid_on': '2026-10-02',
              'membership': {
                'id': 7,
                'plan': {'id': 2, 'name': 'Monthly'},
              },
              'voided': true,
            },
          ],
        }),
      },
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));

    final plan = (await container.read(billingRepositoryProvider).plans()).single;
    final receipt = (await container.read(billingRepositoryProvider).invoices()).single;

    expect(plan.durationDays, 31);
    expect(adapter.requests.last.path, '/me/gyms/bole-iron-gym/payments');
    expect(receipt.number, 'DG-000088');
    expect(receipt.description, 'Monthly plan');
    expect(receipt.status, InvoiceStatus.voided);
    expect(receipt.receipt?.method, 'telebirr');
  });

  test('reads what the member pays: a group price, a code price, or the list price', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': [
          {
            'id': 2,
            'name': 'Monthly',
            'price': money(150000),
            'price_with_code': money(135000),
            'your_price': money(120000),
            'your_discount': {'source': 'discount_group', 'name': 'Student'},
            'starts_on': '2026-10-14',
            'ends_on': '2026-11-12',
          },
          {
            'id': 3,
            'name': 'Quarterly',
            'price': money(400000),
            'price_with_code': money(360000),
            'your_price': money(360000),
            'your_discount': {'source': 'promo_code', 'name': 'NEWYEAR'},
            'starts_on': '2026-10-14',
            'ends_on': '2027-01-11',
          },
          {
            'id': 4,
            'name': 'Annual',
            'price': money(1400000),
            'starts_on': '2026-10-14',
            'ends_on': '2027-10-13',
          },
        ],
      }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));

    final [monthly, quarterly, annual] = await container.read(billingRepositoryProvider).plans();

    expect((monthly.pays.amountMinor, monthly.discountName, monthly.discountFromCode), (120000, 'Student', false));
    expect(monthly.priceWithCode?.amountMinor, 135000);
    expect((quarterly.pays.amountMinor, quarterly.discountName, quarterly.discountFromCode), (360000, 'NEWYEAR', true));
    expect((annual.pays.amountMinor, annual.yourPrice, annual.discountName), (1400000, null, null));
  });

  test('asks for plans with the code, and buys with it', () async {
    final adapter = StubAdapter(
      (request) => request.method == 'GET'
          ? jsonResponse(200, {'data': <Object?>[]})
          : jsonResponse(201, {
              'data': {'id': 31, 'status': 'pending', 'amount': money(135000), 'checkout_url': 'https://checkout.chapa.co/x'},
            }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final billing = container.read(billingRepositoryProvider);

    await billing.plans(promoCode: 'NEWYEAR');
    await billing.startPayment(planId: '2', promoCode: 'NEWYEAR');
    await billing.startPayment(planId: '3');

    expect(adapter.requests[0].queryParameters, {'promo_code': 'NEWYEAR'});
    expect(adapter.requests[1].data, {'promo_code': 'NEWYEAR'});
    expect(adapter.requests[2].data, isNull);
  });

  group('the fake backend\'s codes', () {
    Future<ProviderContainer> member(String phone) async => ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: true,
        signedInAs: Profile(
          user: User(id: '01K7Z5B2W8R3M5N7Q9S1T3V5X0', name: 'Abebe Kebede', phone: phone),
          organizations: const [boleGym],
        ),
      ),
    );

    test('NEWYEAR lowers Monthly and Quarterly but not Annual; the better of code and group wins', () async {
      final container = await member('+251912345678');
      final codes = container.read(promoCodeProvider.notifier);
      await codes.apply('newyear');
      final plans = await container.read(plansProvider.future);

      expect(container.read(promoCodeProvider), 'NEWYEAR');
      expect([for (final plan in plans) (plan.name, plan.pays.amountMinor, plan.discountFromCode)], [
        ('Monthly', 135000, true),
        ('Quarterly', 360000, true),
        ('Annual', 1400000, false),
      ]);

      final student = await member(FakeBackend.studentPhone);
      await student.read(promoCodeProvider.notifier).apply('NEWYEAR');
      final monthly = (await student.read(plansProvider.future)).first;
      expect((monthly.pays.amountMinor, monthly.discountName), (120000, 'Student'), reason: '20% beats 10%');
    });

    test('a used or unknown code is refused with the API\'s reason and not applied', () async {
      final container = await member('+251912345678');

      await expectLater(
        container.read(promoCodeProvider.notifier).apply('USED'),
        throwsA(
          isA<ValidationFailure>().having(
            (failure) => failure.fieldErrors['promo_code'],
            'promo_code',
            ['You have already used this code.'],
          ),
        ),
      );
      expect(container.read(promoCodeProvider), isNull);
    });

    test('buying with the code charges its price', () async {
      final container = await member('+251912345678');
      final attempt = await container.read(billingRepositoryProvider).startPayment(planId: '11', promoCode: 'NEWYEAR');
      expect(attempt.amount.amountMinor, 135000);
    });
  });

  group('invoices the gym raised (ADR 0071)', () {
    // As the API's MyInvoicesController describes one.
    final towels = {
      'id': 309,
      'number': 'INV-9',
      'status': 'part_paid',
      'issued_on': '2026-12-01',
      'due_on': '2026-12-15',
      'overdue': true,
      'branch': {'id': 1, 'name': 'Bole'},
      'lines': [
        {'description': 'Towel', 'quantity': 2, 'unit_price': money(5000), 'amount': money(10000)},
        {'description': 'Padlock', 'quantity': 1, 'unit_price': money(15000), 'amount': money(15000)},
      ],
      'note': '  Two towels not given back.  ',
      'repeating': false,
      'total': money(25000),
      'amount_paid': money(10000),
      'balance_due': money(15000),
      'cancelled': false,
    };

    test('lists, opens and pays them in the gym\'s path', () async {
      final adapter = StubAdapter(
        (request) => switch (request.path) {
          '/me/gyms/bole-iron-gym/invoices' => jsonResponse(200, {
            'data': [towels],
          }),
          '/me/gyms/bole-iron-gym/invoices/309' => jsonResponse(200, {'data': towels}),
          _ => jsonResponse(201, {
            'data': {
              'id': 41,
              'status': 'pending',
              'amount': money(15000),
              'checkout_url': 'https://checkout.chapa.co/checkout/payment/inv',
              'membership_id': null,
              'invoice_id': 309,
              'payment': null,
            },
          }),
        },
      );
      final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
      final billing = container.read(billingRepositoryProvider);

      final invoices = await billing.memberInvoices();
      final invoice = await billing.memberInvoice('309');
      final attempt = await billing.startPayment(memberInvoiceId: '309');

      expect(adapter.requests.map((request) => '${request.method} ${request.path}'), [
        'GET /me/gyms/bole-iron-gym/invoices',
        'GET /me/gyms/bole-iron-gym/invoices/309',
        'POST /me/gyms/bole-iron-gym/invoices/309/payment-link',
      ]);
      expect(invoices.single.number, 'INV-9');
      expect(invoice.status, MemberInvoiceStatus.partPaid);
      expect(invoice.overdue, isTrue);
      expect(invoice.title, 'Towel +1');
      expect(invoice.lines.first.quantity, 2);
      expect(invoice.lines.first.unitPrice.amountMinor, 5000);
      expect(invoice.branchName, 'Bole');
      expect(invoice.note, 'Two towels not given back.');
      expect(invoice.balanceDue.amountMinor, 15000);
      expect(invoice.canPay, isTrue);
      expect(attempt.memberInvoiceId, '309');
      expect(attempt.amount.amountMinor, 15000);
    });

    test('a paid or cancelled one can\'t be paid; new statuses still read', () {
      Map<String, Object?> withStatus(String status, {Object? cancelled = false}) =>
          {...towels, 'status': status, 'balance_due': money(0), 'cancelled': cancelled};

      expect(memberInvoiceFromJson(withStatus('paid')).canPay, isFalse);
      expect(memberInvoiceFromJson(withStatus('cancelled', cancelled: true)).status, MemberInvoiceStatus.cancelled);
      expect(memberInvoiceFromJson(withStatus('written_off')).status, MemberInvoiceStatus.unknown);
      // The staff API's shape: `cancelled` and `repeating` as objects.
      final staffShape = memberInvoiceFromJson({
        ...withStatus('written_off', cancelled: {'at': '2026-12-02T10:00:00+03:00', 'reason': 'Raised twice'}),
        'repeating': {'id': 4},
      });
      expect(staffShape.status, MemberInvoiceStatus.cancelled);
      expect(staffShape.repeating, isTrue);
      expect(memberInvoiceFromJson({...towels, 'note': null}).note, isNull);
    });

    test('receipts name the invoice, class pass or shop sale they paid', () {
      Map<String, Object?> payment(Map<String, Object?> about) => {
        'id': 90,
        'receipt_number': 'R-2026-0158',
        'type': 'payment',
        'amount': money(10000),
        'method': 'cash',
        'paid_on': '2026-12-06',
        'membership': null,
        'training_pack': null,
        'class_pass': null,
        'invoice': null,
        'shop_sale': null,
        ...about,
      };

      expect(invoiceFromJson(payment({'invoice': {'id': 309, 'number': 'INV-9'}})).description, 'Invoice INV-9');
      expect(invoiceFromJson(payment({'shop_sale': {'id': 4, 'number': 'SALE-4'}})).description, 'Shop SALE-4');
      expect(invoiceFromJson(payment({'class_pass': {'id': 2, 'name': '10 classes'}})).description, '10 classes');
      expect(
        invoiceFromJson(payment({'type': 'refund', 'invoice': {'id': 309, 'number': 'INV-9'}})).description,
        'Invoice INV-9 refund',
      );
    });

    test('money moved between plans is neither a payment nor a refund', () {
      Map<String, Object?> moved(String type, String plan, {String method = 'plan_change'}) => {
        'id': 91,
        'receipt_number': 'R-2026-0159',
        'type': type,
        'amount': money(90000),
        'method': method,
        'paid_on': '2026-12-06',
        'membership': {
          'id': 7,
          'plan': {'id': 2, 'name': plan},
        },
      };
      expect(invoiceFromJson(moved('refund', 'Monthly')).moved, (planName: 'Monthly', offTheOldPlan: true));
      expect(invoiceFromJson(moved('payment', 'Quarterly')).moved, (planName: 'Quarterly', offTheOldPlan: false));
      expect(invoiceFromJson(moved('refund', 'Monthly', method: 'cash')).moved, isNull);
    });

  });
}
