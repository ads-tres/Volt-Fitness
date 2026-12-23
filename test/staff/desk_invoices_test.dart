import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/invoices/data/desk_invoices_repository.dart';
import 'package:gym_mobile/staff/features/invoices/domain/desk_invoice.dart';
import 'package:gym_mobile/staff/features/member/data/member_profile_repository.dart';

import '../support/test_doubles.dart';

void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

  /// An invoice as the API's InvoiceResource describes it.
  Map<String, Object?> invoiceOf({Map<String, Object?> extra = const {}}) => {
    'id': 309,
    'number': 'INV-9',
    'member': {'id': 4, 'full_name': 'Meron Bekele', 'phone': '+251944567890'},
    'branch': {'id': 1, 'code': 'MAIN', 'name': 'Main Branch'},
    'status': 'part_paid',
    'issued_on': '2026-09-29',
    'due_on': '2026-10-06',
    'overdue': true,
    'lines': [
      {
        'id': 1,
        'charge_id': 2,
        'description': 'Towel',
        'quantity': 2,
        'unit_price': money(5000),
        'amount': money(10000),
      },
    ],
    'total': money(10000),
    'amount_paid': money(4000),
    'balance_due': money(6000),
    'note': ' ',
    'repeating': {'id': 5},
    'issued_by': {'id': 1, 'name': 'Demo Owner'},
    'cancelled': null,
    ...extra,
  };

  Future<DeskInvoicesRepository> desk({StubAdapter? adapter, String phone = FakeFrontDesk.staffPhone}) async {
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
    return container.read(deskInvoicesRepositoryProvider);
  }

  test('reads an invoice: its lines, what is paid and owed, and why it was cancelled', () {
    final invoice = deskInvoiceFromJson(invoiceOf());
    expect((invoice.number, invoice.status, invoice.overdue), ('INV-9', DeskInvoiceStatus.partPaid, true));
    expect(invoice.dueOn, LocalDate(2026, 10, 6));
    expect(invoice.lines.single.quantity, 2);
    expect(invoice.balanceDue, const Money(6000, 'ETB'));
    expect((invoice.note, invoice.repeats, invoice.issuedBy), (null, true, 'Demo Owner'));

    final cancelled = deskInvoiceFromJson(
      invoiceOf(
        extra: {
          'status': 'cancelled',
          'overdue': false,
          'due_on': null,
          'repeating': null,
          'cancelled': {'at': '2026-10-01T00:00:00Z', 'reason': 'Raised to the wrong member'},
        },
      ),
    );
    expect(cancelled.status.isOwing, isFalse);
    expect((cancelled.dueOn, cancelled.repeats, cancelled.cancelReason), (null, false, 'Raised to the wrong member'));
    expect(deskInvoiceFromJson(invoiceOf(extra: {'status': 'disputed'})).status, DeskInvoiceStatus.unknown);
  });

  test('a receipt says what it was paid for: training, a class pass, an invoice or a sale', () {
    DeskReceipt receipt(Map<String, Object?> paidFor) => deskReceiptFromJson({
      'id': 1,
      'receipt_number': 'R-1',
      'type': 'payment',
      'amount': money(100),
      'method': 'cash',
      'paid_on': '2026-10-14',
      'membership': null,
      ...paidFor,
    });
    expect(
      receipt({
        'training_pack': {
          'id': 1,
          'package': {'id': 1, 'name': '10 sessions'},
        },
      }).paidFor,
      '10 sessions',
    );
    expect(
      receipt({
        'class_pass': {'id': 1, 'name': '5 classes'},
      }).paidFor,
      '5 classes',
    );
    expect(
      receipt({
        'invoice': {'id': 1, 'number': 'INV-7'},
      }).invoiceNumber,
      'INV-7',
    );
    expect(
      receipt({
        'shop_sale': {'id': 1, 'number': 'S-3'},
      }).saleNumber,
      'S-3',
    );
  });

  test('raises, lists and cancels as the API reads them', () async {
    final adapter = StubAdapter(
      (request) => request.method == 'GET'
          ? jsonResponse(200, {
              'data': [invoiceOf()],
              'links': {'next': 'https://api.test/invoices?page=2'},
            })
          : jsonResponse(201, {'data': invoiceOf()}),
    );
    final invoices = await desk(adapter: adapter);

    await invoices.raise(
      4,
      const [
        NewInvoiceLine.charge(2, quantity: 2),
        NewInvoiceLine.other(description: ' A lost key ', unitPrice: Money(15050, 'ETB')),
      ],
      dueOn: LocalDate(2026, 10, 21),
      note: ' ',
    );
    expect(adapter.requests.last.path, '/organizations/demo-gym/invoices');
    expect(adapter.requests.last.data, {
      'member_id': 4,
      'branch_id': 1,
      'lines': [
        {'charge_id': 2, 'quantity': 2},
        {'description': 'A lost key', 'unit_price': '150.50', 'quantity': 1},
      ],
      'due_on': '2026-10-21',
    });

    final overdue = await invoices.invoices(filter: InvoiceFilter.overdue);
    expect(overdue.hasMore, isTrue);
    expect(adapter.requests.last.queryParameters, {'overdue': 1, 'page': 1});
    await invoices.invoices(memberId: 4, filter: InvoiceFilter.partPaid, page: 2);
    expect(adapter.requests.last.queryParameters, {'member_id': 4, 'status': 'part_paid', 'page': 2});

    await invoices.cancel(309, reason: ' Wrong member ');
    expect(adapter.requests.last.path, '/organizations/demo-gym/invoices/309/cancel');
    expect(adapter.requests.last.data, {'reason': 'Wrong member'});
  });

  test('the fake keeps the API\'s rules: accountants raise none, and a part paid one is not cancelled', () async {
    final accountant = await desk(phone: FakeFrontDesk.accountantPhone);
    await expectLater(accountant.raise(1, const [NewInvoiceLine.charge(1)]), throwsA(isA<ForbiddenFailure>()));

    final owner = await desk();
    await expectLater(
      owner.cancel(309, reason: 'Mistake'),
      throwsA(
        isA<ValidationFailure>().having((failure) => failure.fieldErrors['invoice'], 'invoice', [
          'Something is paid on this invoice. Void the payments first.',
        ]),
      ),
    );
    final cancelled = await owner.cancel(312, reason: 'Found the key');
    expect(cancelled.status, DeskInvoiceStatus.cancelled);
    expect((await owner.invoices(filter: InvoiceFilter.open)).items, isEmpty);
  });
}
