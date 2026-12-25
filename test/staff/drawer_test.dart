import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/cash/data/cash_counts_repository.dart';
import 'package:gym_mobile/staff/features/cash/data/drawer_repository.dart';
import 'package:gym_mobile/staff/features/cash/domain/drawer.dart';

import '../support/test_doubles.dart';

/// Cash that leaves a drawer before its count, as the staff API describes it
/// (the gym platform's ADR 0067, 0068 and 0070).
void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
  Money etb(int birr) => Money(birr * 100, 'ETB');

  Map<String, Object?> handoverOf({Map<String, Object?> extra = const {}}) => {
    'id': 7,
    'kind': 'to_staff',
    'status': 'waiting',
    'amount': money(300000),
    'branch': {'id': 1, 'name': 'Main Branch'},
    'from': {'id': 2, 'name': 'Hana'},
    'to': {'id': 1, 'name': 'Sara'},
    'bank_reference': null,
    'slip_url': null,
    'note': null,
    'handed_at': '2026-10-14T06:00:00+00:00',
    'confirmed_at': null,
    'cancelled_at': null,
    'cancel_reason': null,
    'flagged_unconfirmed': false,
    'counted': false,
    ...extra,
  };

  Map<String, Object?> expenseOf({Map<String, Object?> extra = const {}}) => {
    'id': 5,
    'category': {'id': 6, 'name': 'Cleaning and supplies'},
    'amount': money(12050),
    'paid_on': '2026-10-14',
    'method': 'cash',
    'from_drawer': true,
    'branch': {'id': 1, 'name': 'Main Branch'},
    'payee': 'Selam Supermarket',
    'reference': null,
    'note': null,
    'receipt_url': null,
    'recorded_by': {'id': 2, 'name': 'Hana'},
    'repeating_expense_id': null,
    'voided': false,
    'voided_at': null,
    'void_reason': null,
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

  Future<ProviderContainer> reception() => desk(phone: FakeFrontDesk.twoGymsPhone, role: 'receptionist');

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field], field, [message]));

  Future<int> held(ProviderContainer container) async =>
      (await container.read(cashCountsRepositoryProvider).expected())
          .firstWhere((drawer) => drawer.branchId == 1)
          .expected
          .amountMinor ~/
      100;

  test('reads handovers to a person and to the bank', () {
    final waiting = cashHandoverFromJson(handoverOf(extra: {'flagged_unconfirmed': true}));
    expect(
      (waiting.status, waiting.from.name, waiting.to?.id, waiting.amount),
      (HandoverStatus.waiting, 'Hana', 1, etb(3000)),
    );
    expect((waiting.canCancel, waiting.isLate, waiting.slipUrl), (true, true, null));

    final banked = cashHandoverFromJson(
      handoverOf(
        extra: {
          'kind': 'banked',
          'status': 'banked',
          'to': null,
          'bank_reference': 'FT26',
          'slip_url': 'https://x.test/s',
          'counted': true,
        },
      ),
    );
    expect(
      (banked.status, banked.to, banked.bankReference, banked.slipUrl),
      (HandoverStatus.banked, null, 'FT26', 'https://x.test/s'),
    );
    expect(banked.canCancel, isFalse, reason: 'it is in a closed count');

    for (final status in ['confirmed', 'cancelled', 'something_new']) {
      expect(cashHandoverFromJson(handoverOf(extra: {'status': status})).canCancel, isFalse);
    }
  });

  test('reads expenses, those voided and those of nobody', () {
    final expense = cashExpenseFromJson(expenseOf());
    expect(
      (expense.category, expense.amount, expense.paidOn),
      ('Cleaning and supplies', const Money(12050, 'ETB'), const LocalDate(2026, 10, 14)),
    );
    expect(
      (expense.fromDrawer, expense.payee, expense.recordedBy, expense.voided),
      (true, 'Selam Supermarket', 'Hana', false),
    );
    final other = cashExpenseFromJson(
      expenseOf(
        extra: {'from_drawer': false, 'branch': null, 'recorded_by': null, 'voided': true, 'void_reason': 'Twice'},
      ),
    );
    expect(
      (other.fromDrawer, other.branchName, other.recordedBy, other.voided, other.voidReason),
      (false, null, null, true, 'Twice'),
    );
  });

  test('sends a payout and handovers as the API takes them, as a form when there is a photo', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(201, {'data': request.path.contains('expenses') ? expenseOf() : handoverOf()}),
    );
    final cash = (await desk(adapter: adapter)).read(drawerRepositoryProvider);
    const photo = (bytes: [1, 2, 3], name: 'photo.jpg');

    await cash.pay(branchId: 1, categoryId: 6, amount: const Money(12050, 'ETB'), payee: ' Selam ');
    await cash.handTo(1, branchId: 1, amount: etb(3000), note: ' All of it ');
    await cash.bank(branchId: 1, amount: etb(500), reference: ' FT26 ');
    await cash.cancel(7, reason: ' Wrong amount ');
    await cash.confirm(7);
    await cash.voidExpense(5, reason: ' Twice ');
    expect(
      [
        for (final request in adapter.requests)
          [request.path.replaceFirst('/organizations/demo-gym/', ''), request.data],
      ],
      [
        [
          'expenses',
          {
            'expense_category_id': 6,
            'amount': '120.50',
            'method': 'cash',
            'branch_id': 1,
            'from_drawer': 1,
            'payee': 'Selam',
          },
        ],
        [
          'cash-handovers',
          {'branch_id': 1, 'amount': '3000.00', 'kind': 'to_staff', 'to_staff_id': 1, 'note': 'All of it'},
        ],
        [
          'cash-handovers',
          {'branch_id': 1, 'amount': '500.00', 'kind': 'banked', 'bank_reference': 'FT26'},
        ],
        [
          'cash-handovers/7/cancel',
          {'reason': 'Wrong amount'},
        ],
        ['cash-handovers/7/confirm', null],
        [
          'expenses/5/void',
          {'reason': 'Twice'},
        ],
      ],
    );

    adapter.requests.clear();
    await cash.pay(branchId: 1, categoryId: 6, amount: etb(120), receipt: photo);
    await cash.bank(branchId: 1, amount: etb(500), reference: 'FT26', slip: photo);
    final forms = [for (final request in adapter.requests) request.data as FormData];
    expect(Map.fromEntries(forms.first.fields), {
      'expense_category_id': '6',
      'amount': '120.00',
      'method': 'cash',
      'branch_id': '1',
      'from_drawer': '1',
    });
    expect(forms.map((form) => form.files.single.key), ['receipt', 'slip']);
  });

  test('a lost connection is told as such', () async {
    final container = await desk(
      adapter: StubAdapter(
        (request) => throw DioException.connectionError(requestOptions: request, reason: 'No internet'),
      ),
    );
    // Listened to, as a page does, so it isn't disposed while it loads.
    for (final provider in [cashHandoverProvider(7), handoversToConfirmProvider, cashRecipientsProvider]) {
      final listening = container.listen(provider, (_, _) {});
      for (var waited = 0; listening.read().isLoading && waited < 100; waited++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(listening.read().error, isA<NetworkFailure>());
    }
  });

  group('the fake', () {
    test('takes payouts and handovers off the drawer, and gives them back when they are undone', () async {
      final container = await reception();
      final cash = container.read(drawerRepositoryProvider);
      expect(await held(container), 1000, reason: '500 float + 1,500 taken − 1,000 handed over');

      final paid = await cash.pay(branchId: 1, categoryId: 6, amount: etb(120), payee: 'Selam');
      final banked = await cash.bank(branchId: 1, amount: etb(300), reference: 'FT26');
      expect(await held(container), 580);

      await cash.voidExpense(paid.id, reason: 'Twice');
      await cash.cancel(banked.id, reason: 'Not yet');
      expect(await held(container), 1000);
      await expectLater(
        cash.voidExpense(paid.id, reason: 'Again'),
        refused('expense', 'This expense is already voided.'),
      );

      await cash.pay(branchId: 1, categoryId: 6, amount: etb(100));
      final counts = container.read(cashCountsRepositoryProvider);
      final count = await counts.close(1, counted: etb(900));
      expect(
        (count.float, count.paidOut, count.handedOver, count.difference.amountMinor),
        (etb(500), etb(100), etb(1000), 0),
      );
      expect(await held(container), 500, reason: 'the float stays in');
      final counted = (await cash.expenses()).items.first;
      await expectLater(
        cash.voidExpense(counted.id, reason: 'Late'),
        refused('expense', 'This expense is in a closed cash count. Ask an owner or manager to void it.'),
      );
    });

    test('a handover is confirmed once, by whoever was handed the cash', () async {
      final owner = await desk();
      final cash = owner.read(drawerRepositoryProvider);
      expect(await owner.read(handoversToConfirmProvider.future), 1);
      expect((await cash.confirm(703)).status, HandoverStatus.confirmed);
      await expectLater(
        cash.confirm(703),
        refused('cash_handover', 'This handover is already confirmed, cancelled or counted.'),
      );
      await expectLater(
        (await reception()).read(drawerRepositoryProvider).confirm(703),
        throwsA(isA<ForbiddenFailure>()),
      );
    });

    test('shows each role what it sees, and trainers nothing', () async {
      Future<List<List<int>>> seenBy(ProviderContainer container) async {
        final cash = container.read(drawerRepositoryProvider);
        return [
          [for (final handover in (await cash.handovers()).items) handover.id],
          [for (final expense in (await cash.expenses()).items) expense.id],
        ];
      }

      expect(await seenBy(await desk()), [
        [703, 702, 701],
        [502, 501],
      ]);
      expect(await seenBy(await reception()), [
        [703, 701],
        [502],
      ]);
      expect(await seenBy(await desk(phone: FakeFrontDesk.accountantPhone, role: 'accountant')), [
        [703, 702, 701],
        [502, 501],
      ]);
      final trainer = (await desk(phone: FakeFrontDesk.trainerPhone, role: 'trainer')).read(drawerRepositoryProvider);
      await expectLater(trainer.handovers(), throwsA(isA<ForbiddenFailure>()));
      await expectLater(trainer.expenses(), throwsA(isA<ForbiddenFailure>()));
    });

    test('owners choose from everyone who takes cash but themselves', () async {
      final recipients = await (await desk()).read(cashRecipientsProvider.future);
      expect(recipients.people.map((person) => person.name), ['Demo Accountant']);
      expect(recipients.isEveryone, isTrue);
    });

    test('receptionists choose from those handed cash before, as they may not list the staff', () async {
      final recipients = await (await reception()).read(cashRecipientsProvider.future);
      expect(recipients.people, [(id: 1, name: 'Demo Owner')]);
      expect(recipients.isEveryone, isFalse);
    });

    test('refuses handing cash to someone who doesn\'t take it', () async {
      final cash = (await desk()).read(drawerRepositoryProvider);
      const message = 'Cash is handed to an owner, a manager or an accountant of the gym, not to yourself.';
      await expectLater(cash.handTo(1, branchId: 1, amount: etb(10)), refused('to_staff_id', message));
      await expectLater(cash.handTo(4, branchId: 1, amount: etb(10)), refused('to_staff_id', message));
    });
  });
}
