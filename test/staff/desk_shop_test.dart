import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/cash/data/cash_counts_repository.dart';
import 'package:gym_mobile/staff/features/invoices/data/desk_invoices_repository.dart';
import 'package:gym_mobile/staff/features/member/data/member_profile_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';
import 'package:gym_mobile/staff/features/shop/data/desk_shop_repository.dart';
import 'package:gym_mobile/staff/features/shop/domain/desk_shop.dart';

import '../support/test_doubles.dart';

/// The desk shop, as the staff API describes it (the gym platform's ADR
/// 0073).
void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
  Money etb(int birr) => Money(birr * 100, 'ETB');

  Map<String, Object?> saleOf({Map<String, Object?> extra = const {}}) => {
    'id': 4,
    'number': 'SALE-4',
    'member': null,
    'branch': {'id': 1, 'code': 'MAIN', 'name': 'Main Branch'},
    'sold_on': '2026-10-14',
    'lines': [
      {
        'id': 1,
        'product_id': 1,
        'description': 'Water 500 ml',
        'quantity': 2,
        'unit_price': money(2500),
        'amount': money(5000),
      },
    ],
    'total': money(5000),
    'invoice': null,
    'payments': [
      {'id': 9, 'receipt_number': 'R-000009', 'method': 'cash', 'amount': money(5000), 'voided': false},
    ],
    'sold_by': {'id': 2, 'name': 'Hana'},
    'voided': null,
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

  test('reads the stock at each branch', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': [
          {
            'product': {'id': 1, 'name': 'Water 500 ml', 'price': money(2500), 'low_stock_at': 5},
            'branches': [
              {'id': 1, 'name': 'Main Branch', 'in_stock': 22},
              {'id': 2, 'name': 'Bole Branch', 'in_stock': 3},
            ],
            'running_low': true,
          },
        ],
      }),
    );
    final water = (await (await desk(adapter: adapter)).read(deskShopRepositoryProvider).stock()).single;
    expect(adapter.requests.single.path, '/organizations/demo-gym/stock');
    expect(
      (water.name, water.price, water.lowStockAt, water.isRunningLow),
      ('Water 500 ml', const Money(2500, 'ETB'), 5, true),
    );
    expect((water.leftAt(1), water.leftAt(2), water.leftAt(9)), (22, 3, 0));
  });

  test('reads sales to a walk-in, on an invoice and voided', () {
    final paid = shopSaleFromJson(saleOf());
    expect((paid.number, paid.buyer, paid.total, paid.soldBy), ('SALE-4', null, etb(50), 'Hana'));
    expect(paid.lines.single, (
      name: 'Water 500 ml',
      quantity: 2,
      unitPrice: const Money(2500, 'ETB'),
      amount: etb(50),
    ));
    expect(paid.payments.single, (receiptNumber: 'R-000009', method: 'cash', amount: etb(50), voided: false));
    expect((paid.isVoided, paid.invoiceNumber), (false, null));

    final later = shopSaleFromJson(
      saleOf(
        extra: {
          'member': {'id': 3, 'full_name': 'Hana Girma', 'phone': '+251933456789'},
          'invoice': {'id': 7, 'number': 'INV-7'},
          'payments': <Object?>[],
          'voided': {'at': '2026-10-14T06:00:00Z', 'reason': 'Brought back'},
        },
      ),
    );
    expect((later.buyer?.id, later.invoiceNumber, later.payments.length), (3, 'INV-7', 0));
    expect((later.isVoided, later.voidReason), (true, 'Brought back'));
  });

  test('sends sales, deliveries, counts and filters as the API takes them', () async {
    final adapter = StubAdapter(
      (request) => switch (request.path.split('/').last) {
        'counts' => jsonResponse(201, {
          'data': {'product_id': 1, 'branch_id': 1, 'counted': 20, 'difference': -2},
        }),
        'shop-sales' when request.method == 'GET' => jsonResponse(200, {
          'data': [saleOf()],
        }),
        _ => jsonResponse(201, {'data': saleOf()}),
      },
    );
    final shop = (await desk(adapter: adapter)).read(deskShopRepositoryProvider);

    await shop.sell({1: 2, 2: 1}, memberId: null, method: DeskPaymentMethod.cash, reference: 'left over');
    await shop.sell({1: 1}, memberId: 3, method: DeskPaymentMethod.telebirr, reference: ' TB1 ');
    await shop.sell({1: 1}, memberId: 3, method: null, dueOn: const LocalDate(2026, 10, 20));
    await shop.sell({1: 1}, memberId: 3, method: null);
    await shop.receive({1: 24, 2: 6}, note: ' From Moha ');
    expect(await shop.count(1, 20, note: ' '), -2);
    await shop.voidSale(4, reason: ' Mistake ');
    expect(
      [
        for (final request in adapter.requests)
          [request.path.replaceFirst('/organizations/demo-gym/', ''), request.data],
      ],
      [
        [
          'shop-sales',
          {
            'branch_id': 1,
            'lines': [
              {'product_id': 1, 'quantity': 2},
              {'product_id': 2, 'quantity': 1},
            ],
            'how': 'cash',
          },
        ],
        [
          'shop-sales',
          {
            'branch_id': 1,
            'member_id': 3,
            'lines': [
              {'product_id': 1, 'quantity': 1},
            ],
            'how': 'telebirr',
            'reference': 'TB1',
          },
        ],
        [
          'shop-sales',
          {
            'branch_id': 1,
            'member_id': 3,
            'lines': [
              {'product_id': 1, 'quantity': 1},
            ],
            'how': 'invoice',
            'due_on': '2026-10-20',
          },
        ],
        [
          'shop-sales',
          {
            'branch_id': 1,
            'member_id': 3,
            'lines': [
              {'product_id': 1, 'quantity': 1},
            ],
            'how': 'invoice',
          },
        ],
        [
          'stock/deliveries',
          {
            'branch_id': 1,
            'lines': [
              {'product_id': 1, 'quantity': 24},
              {'product_id': 2, 'quantity': 6},
            ],
            'note': 'From Moha',
          },
        ],
        [
          'stock/counts',
          {'branch_id': 1, 'product_id': 1, 'counted': 20},
        ],
        [
          'shop-sales/4/void',
          {'reason': 'Mistake'},
        ],
      ],
    );

    adapter.requests.clear();
    for (final filter in ShopSaleFilter.values) {
      await shop.sales(filter);
    }
    expect(adapter.requests.map((request) => request.queryParameters), [
      {'page': 1},
      {'walk_in': 1, 'page': 1},
      {'voided': 1, 'page': 1},
    ]);
  });

  group('the fake', () {
    Future<int> left(DeskShopRepository shop, int productId) async =>
        (await shop.stock()).firstWhere((product) => product.id == productId).leftAt(1);

    Future<int> drawer(ProviderContainer container) async =>
        (await container.read(cashCountsRepositoryProvider).expected())
            .firstWhere((drawer) => drawer.branchId == 1)
            .expected
            .amountMinor ~/
        100;

    test('a sale in cash takes the stock and fills the drawer; voiding it undoes both', () async {
      final container = await desk();
      final shop = container.read(deskShopRepositoryProvider);
      final before = await drawer(container);

      final sale = await shop.sell({1: 2, 2: 1}, memberId: null, method: DeskPaymentMethod.cash);
      expect((sale.number, sale.total, sale.buyer), ('SALE-3', etb(170), null));
      expect((await left(shop, 1), await left(shop, 2), await drawer(container)), (20, 8, before + 170));

      final voided = await shop.voidSale(sale.id, reason: 'Mistake');
      expect((voided.isVoided, voided.payments.single.voided), (true, true));
      expect((await left(shop, 1), await left(shop, 2), await drawer(container)), (22, 9, before));
      await expectLater(shop.voidSale(sale.id, reason: 'Again'), refused('sale', 'This sale is already voided.'));
    });

    test('a member\'s sale shows in their payments, or on an invoice to pay later', () async {
      final container = await desk();
      final shop = container.read(deskShopRepositoryProvider);
      await shop.sell({3: 1}, memberId: 3, method: DeskPaymentMethod.telebirr, reference: 'TB99');
      final receipt = (await container.read(memberProfileRepositoryProvider).payments(3)).items.first;
      expect((receipt.saleNumber, receipt.amount), ('SALE-3', etb(60)));
      await expectLater(
        shop.sell({3: 1}, memberId: null, method: DeskPaymentMethod.telebirr, reference: 'TB99'),
        refused('reference', 'This transaction number is already recorded, on receipt R-000001.'),
      );

      final later = await shop.sell({2: 1}, memberId: 3, method: null, dueOn: const LocalDate(2026, 10, 20));
      expect((later.invoiceNumber, later.payments.length), ('INV-13', 0));
      final invoices = container.read(deskInvoicesRepositoryProvider);
      final invoice = (await invoices.invoices(memberId: 3)).items.single;
      expect((invoice.number, invoice.balanceDue, invoice.dueOn), ('INV-13', etb(120), const LocalDate(2026, 10, 20)));
      await expectLater(
        invoices.cancel(invoice.id, reason: 'Mistake'),
        refused('invoice', 'This invoice is for shop sale SALE-4. Void the sale instead, so its stock goes back.'),
      );

      await container
          .read(deskPaymentsRepositoryProvider)
          .record(DueKind.invoice, invoice.id, amount: etb(20), method: DeskPaymentMethod.cash);
      await expectLater(
        shop.voidSale(later.id, reason: 'Mistake'),
        refused('sale', 'Something is paid on its invoice INV-13. Void those payments first.'),
      );
    });

    test('refuses more than is left, and paying later as a walk-in', () async {
      final shop = (await desk()).read(deskShopRepositoryProvider);
      await expectLater(
        shop.sell({4: 2}, memberId: null, method: DeskPaymentMethod.cash),
        refused('lines', 'Only 1 Gym towel left at Main Branch.'),
      );
      await shop.sell({4: 1}, memberId: null, method: DeskPaymentMethod.cash);
      await expectLater(
        shop.sell({4: 1}, memberId: null, method: DeskPaymentMethod.cash),
        refused('lines', 'No Gym towel left at Main Branch.'),
      );
      await expectLater(
        shop.sell({1: 1}, memberId: null, method: null),
        refused('member_id', 'Only a member can pay later on an invoice. Choose the member, or take the payment now.'),
      );
    });

    test('deliveries fill the shelf, counts correct it, and each role does its part', () async {
      final shop = (await desk()).read(deskShopRepositoryProvider);
      expect(
        [
          for (final product in await shop.stock())
            if (product.isRunningLow) product.name,
        ],
        ['Gym towel'],
      );
      await shop.receive({4: 5});
      expect([
        for (final product in await shop.stock())
          if (product.isRunningLow) product.name,
      ], isEmpty);
      expect(await shop.count(4, 5), -1);
      expect(await left(shop, 4), 5);

      final reception = (await desk(
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(deskShopRepositoryProvider);
      await reception.receive({1: 1});
      await expectLater(reception.count(1, 1), throwsA(isA<ForbiddenFailure>()));
      await expectLater(reception.voidSale(951, reason: 'Mistake'), throwsA(isA<ForbiddenFailure>()));

      final accountant = (await desk(
        phone: FakeFrontDesk.accountantPhone,
        role: 'accountant',
      )).read(deskShopRepositoryProvider);
      expect((await accountant.sales(ShopSaleFilter.all)).items.map((sale) => sale.number), ['SALE-2', 'SALE-1']);
      expect((await accountant.sales(ShopSaleFilter.voided)).items.map((sale) => sale.number), ['SALE-2']);
      await expectLater(accountant.receive({1: 1}), throwsA(isA<ForbiddenFailure>()));
      await expectLater(
        accountant.sell({1: 1}, memberId: null, method: DeskPaymentMethod.cash),
        throwsA(isA<ForbiddenFailure>()),
      );

      final trainer = (await desk(phone: FakeFrontDesk.trainerPhone, role: 'trainer')).read(deskShopRepositoryProvider);
      await expectLater(trainer.stock(), throwsA(isA<ForbiddenFailure>()));
      await expectLater(trainer.sales(ShopSaleFilter.all), throwsA(isA<ForbiddenFailure>()));
    });
  });
}
