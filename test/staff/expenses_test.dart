import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/expenses/data/expenses_repository.dart';
import 'package:gym_mobile/staff/features/numbers/data/insights_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';

import '../support/test_doubles.dart';

void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
  const thisMonth = ExpenseQuery(from: LocalDate(2026, 10, 1), to: LocalDate(2026, 10, 14));
  const photo = (bytes: [1, 2, 3], name: 'receipt.jpg');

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

  Future<String?> refusal(Future<void> Function() call, String field) async {
    try {
      await call();
    } on ValidationFailure catch (failure) {
      return failure.fieldErrors[field]?.single;
    }
    return null;
  }

  test('reads a voided expense of the whole gym and its totals, and asks for the whole gym\'s as the API takes it', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': [
          {
            'id': 9,
            'category': {'id': 1, 'name': 'Rent'},
            'amount': money(3000000),
            'paid_on': '2026-10-01',
            'method': 'bank_transfer',
            'branch': null,
            'payee': 'Bole Properties',
            'receipt_url': null,
            'recorded_by': {'id': 1, 'name': 'Abel'},
            'repeating_expense_id': 3,
            'voided': true,
            'void_reason': 'Paid twice',
          },
        ],
        'totals': {'spent': money(0), 'count': 0},
      }),
    );
    final expenses = (await desk(adapter: adapter)).read(expensesRepositoryProvider);

    final list = await expenses.list(thisMonth.copyWith(branchId: () => 0, categoryId: () => 1));
    expect(adapter.requests.single.path, '/organizations/demo-gym/expenses');
    expect(adapter.requests.single.queryParameters, {
      'from': '2026-10-01',
      'to': '2026-10-14',
      'branch_id': 'gym',
      'expense_category_id': 1,
      'voided': 0,
    });
    final rent = list.expenses.single;
    expect((rent.forWholeGym, rent.voided, rent.voidReason, rent.repeatingExpenseId), (true, true, 'Paid twice', 3));
    expect(rent.amount, const Money(3000000, 'ETB'));
    expect((list.spent, list.count), (const Money(0, 'ETB'), 0));
  });

  test('sends an expense as JSON, or as a form with its receipt', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(201, {
        'data': {
          'id': 10,
          'category': {'id': 3, 'name': 'Supplies'},
          'amount': money(400000),
          'paid_on': '2026-10-14',
          'method': 'cash',
          'branch': {'id': 1, 'name': 'Main Branch'},
          'recorded_by': {'id': 1, 'name': 'Abel'},
        },
      }),
    );
    final expenses = (await desk(adapter: adapter)).read(expensesRepositoryProvider);
    const supplies = NewExpense(
      categoryId: 3,
      amount: Money(400000, 'ETB'),
      method: DeskPaymentMethod.cash,
      branchId: 1,
      payee: ' ',
      note: 'Mops',
    );

    await expenses.record(supplies);
    expect(adapter.requests.last.data, {'expense_category_id': 3, 'amount': '4000.00', 'method': 'cash', 'branch_id': 1, 'note': 'Mops'});

    final recorded = await expenses.record(supplies, receipt: photo);
    final form = adapter.requests.last.data as FormData;
    expect(Map.fromEntries(form.fields), {
      'expense_category_id': '3',
      'amount': '4000.00',
      'method': 'cash',
      'branch_id': '1',
      'note': 'Mops',
    });
    expect(form.files.single.key, 'receipt');
    expect(form.files.single.value.filename, 'receipt.jpg');
    expect(recorded.branchName, 'Main Branch');
  });

  test('the fake records an expense of the whole gym with its receipt and counts it, but not a voided one', () async {
    final expenses = (await desk()).read(expensesRepositoryProvider);
    final before = await expenses.list(thisMonth);
    expect(before.expenses.map((expense) => expense.categoryName), ['Supplies'], reason: 'the voided bill is left out');
    expect(before.spent, const Money(120000, 'ETB'));

    final rent = await expenses.record(
      const NewExpense(categoryId: 1, amount: Money(3000000, 'ETB'), method: DeskPaymentMethod.bankTransfer),
      receipt: photo,
    );
    expect((rent.forWholeGym, rent.receiptUrl != null, rent.paidOn), (true, true, const LocalDate(2026, 10, 14)));

    final after = await expenses.list(thisMonth.copyWith(withVoided: true));
    expect(after.expenses.map((expense) => expense.categoryName), ['Rent', 'Electricity', 'Supplies']);
    expect((after.spent, after.count), (const Money(3120000, 'ETB'), 2));
  });

  test("the fake keeps the API's rules for recording and voiding", () async {
    final expenses = (await desk()).read(expensesRepositoryProvider);
    NewExpense spend({int category = 3, int amount = 10000, LocalDate? paidOn}) =>
        NewExpense(categoryId: category, amount: Money(amount, 'ETB'), method: DeskPaymentMethod.cash, branchId: 1, paidOn: paidOn);

    expect(await refusal(() => expenses.record(spend(category: 4)), 'expense_category_id'), 'This category is archived. Choose another.');
    expect(await refusal(() => expenses.record(spend(amount: 0)), 'amount'), 'Enter how much was spent.');
    expect(
      await refusal(() => expenses.record(spend(paidOn: const LocalDate(2026, 10, 15))), 'paid_on'),
      "The day it was paid can't be after today.",
    );
    expect(
      await refusal(() => expenses.record(spend(), receipt: (bytes: [1], name: 'receipt.docx')), 'receipt'),
      'The receipt must be a photo (JPEG, PNG or WebP) or a PDF.',
    );

    expect(await refusal(() => expenses.voidExpense(13, ' '), 'reason'), 'Say why the expense is voided.');
    final voided = await expenses.voidExpense(13, 'Wrong amount');
    expect((voided.voided, voided.voidReason), (true, 'Wrong amount'));
    expect(await refusal(() => expenses.voidExpense(13, 'Again'), 'expense'), 'This expense is already voided.');

    final withReceipt = await expenses.attachReceipt(12, photo);
    expect(withReceipt.receiptUrl, isNotNull);
  });

  test('the fake refuses expenses to the receptionist, and lists only categories that are not archived', () async {
    final owner = (await desk()).read(expensesRepositoryProvider);
    expect((await owner.categories()).map((category) => category.name), ['Rent', 'Electricity', 'Supplies']);

    final receptionist = (await desk(phone: FakeFrontDesk.twoGymsPhone)).read(expensesRepositoryProvider);
    await expectLater(receptionist.list(thisMonth), throwsA(isA<ForbiddenFailure>()));
  });

  test('the fake starts repeating expenses on a day from 1 to 28 and stops them', () async {
    final expenses = (await desk()).read(expensesRepositoryProvider);
    const water = NewExpense(categoryId: 3, amount: Money(50000, 'ETB'), method: DeskPaymentMethod.cash, branchId: 1, payee: 'Water');

    expect(
      await refusal(() => expenses.addRepeating(water, dayOfMonth: 31, startsOn: const LocalDate(2026, 10, 14)), 'day_of_month'),
      'The day of month field must be between 1 and 28.',
    );
    expect(
      await refusal(
        () => expenses.addRepeating(water, dayOfMonth: 5, startsOn: const LocalDate(2026, 11, 1), endsOn: const LocalDate(2026, 10, 30)),
        'ends_on',
      ),
      "It can't end before it starts.",
    );

    final added = await expenses.addRepeating(water, dayOfMonth: 5, startsOn: const LocalDate(2026, 10, 14));
    expect((added.dayOfMonth, added.nextOn, added.branchName), (5, const LocalDate(2026, 11, 5), 'Main Branch'));
    expect((await expenses.repeating()).map((each) => each.payee), ['Bole Properties', 'Water']);

    await expenses.stop(added.id);
    expect((await expenses.repeating()).map((each) => each.payee), ['Bole Properties']);
    final stopped = (await expenses.repeating(stopped: true)).single;
    expect((stopped.stopped, stopped.nextOn), (true, null));
  });

  test("reads profit with a loss and a month without expenses, and leaves the whole gym's out at a branch", () async {
    final insights = (await desk()).read(insightsRepositoryProvider);

    final everywhere = await insights.profit((months: 3, allBranches: true));
    expect(everywhere.withWholeGymExpenses, isTrue);
    final august = everywhere.months.first;
    expect(august.month, DateTime(2026, 8));
    expect(august.byCategory.keys, unorderedEquals(['Rent', 'Equipment']));
    expect(august.profit.amountMinor, august.taken.amountMinor - august.spent.amountMinor);
    expect(august.profit.amountMinor, isNegative, reason: 'the treadmills');

    final atMain = await insights.profit((months: 3, allBranches: false));
    expect(atMain.withWholeGymExpenses, isFalse);
    expect(atMain.months[1].byCategory, isEmpty, reason: "September's rent was the whole gym's");
    expect(atMain.months[1].spent, const Money(0, 'ETB'));
  });
}
