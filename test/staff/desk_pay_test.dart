import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/app/bootstrap.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/core/desk_settings.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/cash/data/drawer_repository.dart';
import 'package:gym_mobile/staff/features/pay/data/pay_repository.dart';
import 'package:gym_mobile/staff/features/pay/domain/staff_pay.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';

import '../support/test_doubles.dart';

/// Staff pay and the bank accounts it goes to (the gym platform's ADR 0080
/// and 0086).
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

  /// The repository as [phone] at the fake.
  Future<PayRepository> payAt(String phone, {FakeFrontDesk? fake}) async =>
      (await desk(phone: phone, fake: fake)).read(payRepositoryProvider);

  Matcher refused(String field, Object message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field]?.single, field, message));

  Map<String, Object?> money(int minor) => {
    'amount_minor': minor,
    'currency': 'ETB',
    'formatted': '${minor / 100} ETB',
  };
  Money birr(int amount) => Money(amount * 100, 'ETB');

  const september = LocalDate(2026, 9, 1);
  const october = LocalDate(2026, 10, 1);

  group('from the API', () {
    final sums = {'earned': money(900000), 'taken_off': money(150000), 'net': money(750000)};
    final inShort = {
      'staff': {'id': 2, 'name': 'Hana Girma', 'role': 'receptionist', 'archived': true},
      'status': 'waiting',
      'basis': 'monthly',
      'rate': money(800000),
      ...sums,
      'to_decide': 2,
      'clock_outs_to_check': 1,
      'needs_agreement_in_writing': true,
      'salary_expenses': money(100000),
    };

    test('reads their own months, and nothing left to give back as none', () async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'advance_left': money(0),
          'data': [
            {
              'id': 9,
              'month': '2026-11',
              'basis': 'hourly',
              'rate': money(5000),
              ...sums,
              'paid_on': '2026-12-01',
              'method': null,
              'reference': ' ',
              'lines': [
                {
                  'kind': 'hours',
                  'amount': money(900000),
                  'note': null,
                  'details': {'minutes': 10800, 'rate_minor': '5000'},
                },
                {'kind': 'something_new', 'amount': money(-150000), 'note': 'Why', 'details': const <Object>[]},
              ],
            },
          ],
        }),
      );
      final mine = await (await desk(adapter: adapter)).read(payRepositoryProvider).mine();
      expect(adapter.requests.single.path, '/organizations/demo-gym/my-pay');
      expect(mine.advanceLeft, isNull);
      final payslip = mine.payslips.single;
      expect((payslip.id, payslip.month), (9, const LocalDate(2026, 11, 1)));
      expect(payslip.terms, (basis: PayBasis.hourly, rate: birr(50)));
      expect(payslip.sums, (earned: birr(9000), takenOff: birr(1500), net: birr(7500)));
      expect(payslip.paid, (on: const LocalDate(2026, 12, 1), method: null, reference: null));
      final [hours, unknown] = payslip.lines;
      expect((hours.details.number('minutes'), hours.details.number('rate_minor')), (10800, 5000));
      expect((unknown.kind, unknown.note, unknown.details.number('minutes')), ('something_new', 'Why', 0));
    });

    test('reads a month of everyone\'s, asking for a branch and a status', () async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'month': '2026-09',
          'totals': {...sums, 'income_tax': money(0), 'pension': money(63000), 'gym_pension': money(99000)},
          'data': [
            inShort,
            {...inShort, 'status': 'something_new', 'basis': 'none', 'rate': null, 'salary_expenses': null},
          ],
          'not_set': [
            {'id': 5, 'name': 'Sara Alemu', 'role': 'trainer'},
          ],
        }),
      );
      final pay = (await desk(adapter: adapter)).read(payRepositoryProvider);
      final month = await pay.month(september, branchId: 2, status: PayStatus.waiting);
      await pay.month(october);
      expect(adapter.requests.first.path, '/organizations/demo-gym/staff-pay');
      expect(adapter.requests.first.queryParameters, {'month': '2026-09', 'branch_id': 2, 'status': 'waiting'});
      expect(adapter.requests.last.queryParameters, {'month': '2026-10'});
      expect((month.incomeTax, month.pension, month.gymPension), (null, birr(630), birr(990)));
      final [hana, other] = month.people;
      expect((hana.person.name, hana.isArchived, hana.status), ('Hana Girma', true, PayStatus.waiting));
      expect((hana.toDecide, hana.clockOutsToCheck, hana.needsAgreement), (2, 1, true));
      expect(hana.salaryExpenses, birr(1000));
      expect((other.status, other.terms.basis, other.salaryExpenses), (PayStatus.unknown, PayBasis.none, null));
      expect(other.status.isOpen, isFalse, reason: 'nothing can be done with a status the app doesn\'t know');
      expect(month.count({PayStatus.waiting}), 1);
      expect(month.notSet.single.name, 'Sara Alemu');
    });

    test('reads one person\'s month, with who did what to it', () async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'month': '2026-09',
          'data': {
            ...inShort,
            'net': money(0),
            'lines': const <Object>[],
            'suggestions': [
              {
                'kind': 'late',
                'amount': money(-10000),
                'decided': null,
                'changed_since_decided': true,
                'details': {'times': 2},
              },
              {
                'kind': 'missed',
                'amount': money(-20000),
                'decided': money(0),
                'changed_since_decided': false,
                'details': const <String, Object?>{},
              },
              {'kind': 'advance', 'amount': money(-20000), 'decided': money(-5000), 'changed_since_decided': false},
            ],
            'agreed_in_writing': true,
            'sent_at': '2026-10-01T09:00:00+03:00',
            'sent_by': {'id': 3, 'name': 'Demo Accountant'},
            'approved_at': '2026-10-02T09:00:00+03:00',
            'approved_by': null,
            'paid_on': '2026-10-03',
            'method': 'cash',
            'reference': 'X',
            'paid_by': {'id': 1, 'name': 'Demo Owner'},
          },
        }),
      );
      final inFull = await (await desk(adapter: adapter)).read(payRepositoryProvider).person(2, september);
      expect(adapter.requests.single.path, endsWith('/staff-pay/2'));
      expect(adapter.requests.single.queryParameters, {'month': '2026-09'});
      expect(
        [for (final each in inFull.suggestions) (each.isToDecide, each.isLeftOut)],
        [(true, false), (false, true), (false, false)],
      );
      expect((inFull.sent?.by, inFull.sent?.at), ('Demo Accountant', DateTime.utc(2026, 10, 1, 6)));
      expect((inFull.approved?.by, inFull.agreedInWriting), ('', true));
      expect(inFull.paid, (
        on: const LocalDate(2026, 10, 3),
        method: null,
        reference: null,
      ), reason: 'nothing was left to pay out, whatever method it names');
    });

    test('sends what was approved and how it was paid', () async {
      final adapter = StubAdapter((sent) => jsonResponse(200, {'data': <String, Object?>{}}));
      final pay = (await desk(adapter: adapter)).read(payRepositoryProvider);
      await pay.approve(2, september, net: birr(7500));
      await pay.approve(2, september, net: birr(7500), agreedInWriting: true);
      await pay.markPaid(2, september, method: DeskPaymentMethod.cash, paidOn: october, reference: 'left from before');
      await pay.markPaid(2, september, method: DeskPaymentMethod.bankTransfer, paidOn: october, reference: ' FT1 ');
      await pay.markPaid(2, september, paidOn: october);
      expect(
        [for (final sent in adapter.requests) sent.data],
        [
          {'month': '2026-09', 'net': '7500.00'},
          {'month': '2026-09', 'net': '7500.00', 'agreed_in_writing': true},
          {'month': '2026-09', 'method': 'cash', 'paid_on': '2026-10-01'},
          {'month': '2026-09', 'method': 'bank_transfer', 'paid_on': '2026-10-01', 'reference': 'FT1'},
          {'month': '2026-09'},
        ],
      );
      expect(adapter.requests.first.path, endsWith('/staff-pay/2/approve'));
      expect(adapter.requests.last.path, endsWith('/staff-pay/2/mark-paid'));
    });

    test('reads and sends bank accounts, without the spaces of the number', () async {
      final account = {
        'id': 7,
        'status': 'waiting',
        'bank': 'cbe',
        'bank_name': 'Commercial Bank of Ethiopia',
        'holder_name': 'Hana Girma',
        'number': '0001234567890',
        'entered_by': 'Hana Girma',
        'entered_at': '2026-10-13T15:00:00Z',
        'refuse_reason': null,
      };
      final adapter = StubAdapter(
        (sent) => switch ((sent.method, sent.path)) {
          ('GET', final path) when path.endsWith('/pay-accounts') => jsonResponse(200, {
            'data': [
              {
                ...account,
                'staff': {'id': 2, 'name': 'Hana Girma', 'role': 'receptionist'},
                'in_use': {...account, 'id': 6},
              },
            ],
          }),
          ('DELETE', _) => jsonResponse(204, null),
          _ => jsonResponse(200, {
            'data': {'in_use': null, 'waiting': account, 'refused': null},
            'banks': [
              {'value': 'cbe', 'name': 'Commercial Bank of Ethiopia'},
            ],
          }),
        },
      );
      final pay = (await desk(adapter: adapter)).read(payRepositoryProvider);
      final mine = await pay.myAccounts();
      expect((mine.inUse, mine.waiting?.number, mine.refused), (null, '0001234567890', null));
      expect(mine.banks, [(value: 'cbe', name: 'Commercial Bank of Ethiopia')]);

      await pay.enterAccount(
        bank: 'other',
        otherBank: ' My bank ',
        holderName: ' Hana Girma ',
        number: '0001 2345-67890',
        numberAgain: '0001234567890',
      );
      expect(
        (adapter.requests.last.method, adapter.requests.last.path),
        ('PUT', '/organizations/demo-gym/my-pay/account'),
      );
      expect(adapter.requests.last.data, {
        'bank': 'other',
        'other_bank': 'My bank',
        'holder_name': 'Hana Girma',
        'number': '0001234567890',
        'number_confirmation': '0001234567890',
      });
      await pay.removeAccount();
      expect(adapter.requests.last.method, 'DELETE');

      final waiting = (await pay.accountsToConfirm()).single;
      expect((waiting.account.id, waiting.person.name, waiting.inUse?.id), (7, 'Hana Girma', 6));
      await pay.confirmAccount(7);
      expect(adapter.requests.last.path, endsWith('/pay-accounts/7/confirm'));
      await pay.refuseAccount(7, reason: ' Not theirs ');
      expect(adapter.requests.last.path, endsWith('/pay-accounts/7/refuse'));
      expect(adapter.requests.last.data, {'reason': 'Not theirs'});
    });
  });

  group('who sees what', () {
    Future<PayRights> rights(String role, {String? staffPay = 'included'}) async {
      final adapter = StubAdapter(
        (sent) => jsonResponse(200, {
          'data': {
            'package': {
              'features': {'staff_pay': ?staffPay},
            },
          },
        }),
      );
      final container = await desk(adapter: adapter, role: role);
      container.listen(payRightsProvider, (_, _) {});
      await container.read(deskPackageLoadProvider.future);
      return container.read(payRightsProvider);
    }

    test('everyone their own, owners and accountants everyone\'s, and only owners approve', () async {
      PayRights right({required bool everyones, required bool owner}) =>
          (seesOwn: true, mayEnterAccount: true, seesEveryones: everyones, isOwner: owner);
      expect(await rights('owner'), right(everyones: true, owner: true));
      expect(await rights('accountant'), right(everyones: true, owner: false));
      for (final role in ['manager', 'receptionist', 'trainer']) {
        expect(await rights(role), right(everyones: false, owner: false), reason: role);
      }
    });

    test('nobody without staff pay, and no new account while a gym finishes with it', () async {
      const none = (seesOwn: false, mayEnterAccount: false, seesEveryones: false, isOwner: false);
      expect(await rights('owner', staffPay: 'not_included'), none);
      expect(await rights('owner', staffPay: null), none, reason: 'an API from before staff pay');
      expect(await rights('owner', staffPay: 'finishing'), (
        seesOwn: true,
        mayEnterAccount: false,
        seesEveryones: true,
        isOwner: true,
      ));
    });
  });

  group('what can\'t be approved', () {
    PayBlock? blockOf(int earned, int takenOff) => PersonPay(
      person: (id: 1, name: 'Hana', role: 'trainer'),
      status: PayStatus.preparing,
      terms: (basis: PayBasis.monthly, rate: null),
      sums: (earned: birr(earned), takenOff: birr(takenOff), net: birr(earned - takenOff)),
    ).block;

    test('nothing at all, or more taken off than earned', () {
      expect(blockOf(0, 0), PayBlock.nothing);
      expect(blockOf(100, 200), PayBlock.tooMuchTakenOff);
      expect(blockOf(100, 100), isNull, reason: 'an advance may take it all');
      expect(blockOf(100, 0), isNull);
    });
  });

  group('at the fake', () {
    test('a month adds up, and an accountant sees it but doesn\'t approve', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
      final owner = await payAt(FakeFrontDesk.staffPhone, fake: fake);
      final month = await owner.month(september);
      expect(
        {for (final each in month.people) each.person.name: (each.status, each.sums.net.amountMinor ~/ 100)},
        {
          'Dawit Tesfaye': (PayStatus.waiting, 6600),
          'Demo Accountant': (PayStatus.paid, 6970),
          'Demo Receptionist': (PayStatus.waiting, 7300),
          'Liya Mekonnen': (PayStatus.approved, 7200),
        },
      );
      expect(month.sums, (earned: birr(31400), takenOff: birr(3330), net: birr(28070)));
      expect((month.incomeTax, month.pension, month.gymPension), (birr(1400), birr(630), birr(990)));
      expect([for (final person in month.notSet) person.name], ['Demo Owner', 'Sara Alemu']);
      expect((await owner.month(september, status: PayStatus.waiting)).people, hasLength(2));
      expect((await owner.month(september, branchId: 2)).people, isEmpty);
      await expectLater(owner.month(const LocalDate(2026, 11, 1)), refused('month', "This month hasn't started yet."));

      final accountant = await payAt(FakeFrontDesk.accountantPhone, fake: fake);
      expect((await accountant.month(september)).people, hasLength(4));
      await expectLater(accountant.approve(2, september, net: birr(7300)), throwsA(isA<ForbiddenFailure>()));
      await expectLater(accountant.accountsToConfirm(), throwsA(isA<ForbiddenFailure>()));
      for (final phone in [FakeFrontDesk.twoGymsPhone, FakeFrontDesk.trainerPhone]) {
        final other = await payAt(phone, fake: fake);
        await expectLater(other.month(september), throwsA(isA<ForbiddenFailure>()));
        await expectLater(other.person(2, september), throwsA(isA<ForbiddenFailure>()));
      }
    });

    test('an owner approves what they were shown, then it is paid once', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
      final container = await desk(fake: fake);
      final owner = container.read(payRepositoryProvider);
      await expectLater(
        owner.markPaid(2, september, method: DeskPaymentMethod.cash, paidOn: october),
        refused('month', "This pay isn't approved yet. An owner approves it first."),
      );
      await expectLater(
        owner.approve(2, september, net: birr(7000)),
        refused('net', startsWith('The pay changed while you looked at it: it is now ')),
      );
      final receptionist = await payAt(FakeFrontDesk.twoGymsPhone, fake: fake);
      expect((await receptionist.mine()).advanceLeft, birr(2000));

      await owner.approve(2, september, net: birr(7300));
      await expectLater(
        owner.approve(2, september, net: birr(7300)),
        refused('month', "This pay is approved, so it can't change. An owner can send it back."),
      );
      final approved = await owner.person(2, september);
      expect((approved.pay.status, approved.approved?.by), (PayStatus.approved, 'Demo Owner'));
      expect(approved.suggestions, isEmpty);
      expect((await receptionist.mine()).advanceLeft, birr(1000), reason: 'what is taken back counts once approved');
      expect((await receptionist.mine()).payslips, hasLength(1), reason: 'seen once paid');

      await expectLater(
        owner.markPaid(2, september, method: DeskPaymentMethod.cash, paidOn: const LocalDate(2026, 10, 15)),
        refused('paid_on', "The day it was paid can't be after today."),
      );
      await owner.markPaid(2, september, method: DeskPaymentMethod.cash, paidOn: october);
      await expectLater(
        owner.markPaid(2, september, method: DeskPaymentMethod.cash, paidOn: october),
        refused('month', 'This pay is already marked paid.'),
      );
      final [newest, _] = (await receptionist.mine()).payslips;
      expect((newest.month, newest.sums.net, newest.paid?.method), (september, birr(7300), 'cash'));

      final spent = (await container.read(drawerRepositoryProvider).expenses()).items.first;
      expect(
        (spent.category, spent.amount, spent.isStaffPay, spent.branchName, spent.payee),
        ('Salaries', birr(7300), true, null, null),
      );
      await expectLater(
        container.read(drawerRepositoryProvider).voidExpense(spent.id, reason: 'Twice'),
        refused('expense', 'This expense is part of staff pay. Undo it there, and it is voided too.'),
      );
    });

    test('more than a third off needs their agreement in writing', () async {
      final owner = await payAt(FakeFrontDesk.staffPhone);
      final before = await owner.person(6, october);
      expect((before.pay.needsAgreement, before.pay.sums.net), (true, birr(4500)));
      await expectLater(
        owner.approve(6, october, net: birr(4500)),
        refused(
          'agreed_in_writing',
          "The gym takes more than a third of the pay off. That needs the person's agreement in writing.",
        ),
      );
      await owner.approve(6, october, net: birr(4500), agreedInWriting: true);
      expect((await owner.person(6, october)).agreedInWriting, isTrue);
    });

    test('an account waits for an owner, and the one before is used until then', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
      final trainer = await payAt(FakeFrontDesk.trainerPhone, fake: fake);
      Future<void> enter(PayRepository pay, {String number = '100055556666', String? again, String bank = 'cbe'}) =>
          pay.enterAccount(bank: bank, holderName: 'Dawit Tesfaye', number: number, numberAgain: again ?? number);

      final before = await trainer.myAccounts();
      expect((before.inUse, before.waiting, before.refused?.refuseReason), (null, null, "The name isn't theirs"));
      expect((before.banks.length, before.banks.first.value, before.banks.last.value), (29, 'cbe', 'other'));
      await expectLater(
        enter(trainer, again: '100055556667'),
        refused('number', 'The number field confirmation does not match.'),
      );
      await expectLater(
        enter(trainer, number: '12345'),
        refused('number', 'An account number has 6 to 24 digits and nothing else.'),
      );
      await expectLater(enter(trainer, bank: 'other'), refused('other_bank', "Type the bank's name."));
      await enter(trainer);
      final entered = await trainer.myAccounts();
      expect((entered.inUse, entered.waiting?.number, entered.refused), (null, '100055556666', null));

      final owner = await payAt(FakeFrontDesk.staffPhone, fake: fake);
      final [liya, dawit] = await owner.accountsToConfirm();
      expect((liya.person.name, liya.inUse?.number), ('Liya Mekonnen', '01320567890100'));
      expect((dawit.person.name, dawit.inUse), ('Dawit Tesfaye', null));
      await owner.confirmAccount(dawit.account.id);
      await expectLater(
        owner.refuseAccount(dawit.account.id, reason: 'Late'),
        refused('account', 'This account no longer waits: it was changed or answered since. Look again.'),
      );
      expect((await trainer.myAccounts()).inUse?.number, '100055556666');
      await expectLater(enter(trainer), refused('number', 'Their pay goes to this account already.'));

      await enter(trainer, number: '200055556666');
      final changing = await trainer.myAccounts();
      expect((changing.inUse?.number, changing.waiting?.number), ('100055556666', '200055556666'));
      await trainer.removeAccount();
      final left = await trainer.myAccounts();
      expect((left.inUse, left.waiting?.number), (null, '200055556666'), reason: 'the one in use goes first');
      await trainer.removeAccount();
      await expectLater(trainer.removeAccount(), throwsA(isA<NotFoundFailure>()));

      await enter(owner, number: '300055556666');
      expect((await owner.myAccounts()).inUse?.number, '300055556666', reason: 'nobody else confirms an owner\'s');
    });

    test('a gym finishing with staff pay still pays, but takes no new account', () async {
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'staff_pay': 'finishing'};
      final owner = await payAt(FakeFrontDesk.staffPhone, fake: fake);
      await owner.approve(2, september, net: birr(7300));
      await expectLater(
        owner.enterAccount(bank: 'cbe', holderName: 'Demo', number: '123456', numberAgain: '123456'),
        refused('month', startsWith("The gym's platform plan no longer includes staff pay.")),
      );
      fake.features = {'staff_pay': 'not_included'};
      await expectLater(owner.month(september), throwsA(isA<Failure>()));
    });
  });
}
