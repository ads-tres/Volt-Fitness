import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/cash/data/cash_counts_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';

import '../support/test_doubles.dart';

void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};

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

  test('reads a count that came up short, and sends a close and a check as the API takes them', () async {
    final adapter = StubAdapter(
      (request) => request.method == 'GET'
          ? jsonResponse(200, {
              'data': [
                {
                  'id': 7,
                  'branch': {'id': 1, 'name': 'Main Branch'},
                  'staff': {'id': 2, 'name': 'Selam'},
                  'expected': money(300000),
                  'counted': money(295000),
                  'difference': money(-5000),
                  'note': 'Wrong change',
                  'closed_at': '2026-10-13T15:00:00Z',
                  'checked': false,
                },
              ],
            })
          : jsonResponse(201, {
              'data': {
                'id': 8,
                'expected': money(100000),
                'counted': money(100000),
                'difference': money(0),
                'closed_at': '2026-10-14T15:00:00Z',
              },
            }),
    );
    final cash = (await desk(adapter: adapter)).read(cashCountsRepositoryProvider);

    final counts = await cash.counts(checked: false);
    expect(adapter.requests.single.queryParameters, {'checked': 0});
    expect(counts.single.difference, const Money(-5000, 'ETB'));
    expect(counts.single.staffName, 'Selam');
    expect(counts.single.float, const Money(0, 'ETB'), reason: 'an older API leaves it out');

    await cash.close(1, counted: const Money(345050, 'ETB'), note: '  ');
    expect(adapter.requests.last.path, '/organizations/demo-gym/cash-counts');
    expect(adapter.requests.last.data, {'branch_id': 1, 'counted': '3450.50'});
    await cash.check(7, note: 'Talked to Selam');
    expect(adapter.requests.last.path, '/organizations/demo-gym/cash-counts/7/check');
    expect(adapter.requests.last.data, {'note': 'Talked to Selam'});
  });

  test('the fake expects the cash taken since the last count, wants a note when off, and starts again', () async {
    final container = await desk();
    final cash = container.read(cashCountsRepositoryProvider);

    final main = (await cash.expected()).firstWhere((branch) => branch.branchId == 1);
    expect((main.expected, main.float, main.taken), (const Money(250000, 'ETB'), const Money(50000, 'ETB'), const Money(200000, 'ETB')));
    expect((main.paidOut.amountMinor, main.handedOver.amountMinor, main.hasParts), (0, 0, true));

    await container.read(deskPaymentsRepositoryProvider).record(DueKind.membership, 101, amount: const Money(50000, 'ETB'), method: DeskPaymentMethod.cash);
    expect((await cash.expected()).firstWhere((branch) => branch.branchId == 1).expected, const Money(300000, 'ETB'));

    expect(
      await refusal(() => cash.close(1, counted: const Money(295000, 'ETB')), 'note'),
      'The cash counted is -50.00 ETB off. Say why in a note.',
    );
    final closed = await cash.close(1, counted: const Money(295000, 'ETB'), note: 'Gave change twice');
    expect(closed.difference, const Money(-5000, 'ETB'));

    expect(
      await refusal(() => cash.close(1, counted: const Money(50000, 'ETB')), 'counted'),
      'There is no cash to count: none was taken at this branch since your last count.',
    );
    expect((await cash.counts()).first.id, closed.id);
  });

  test('the fake lets owners check a count once, shows receptionists only their own, and keeps checking from them', () async {
    final owner = (await desk()).read(cashCountsRepositoryProvider);
    expect((await owner.counts(checked: false)).map((count) => count.staffName), ['Demo Receptionist']);
    await owner.check(1, note: 'Fine');
    expect(await refusal(() => owner.check(1), 'count'), 'This count is already checked.');

    final receptionist = (await desk(phone: FakeFrontDesk.twoGymsPhone)).read(cashCountsRepositoryProvider);
    expect((await receptionist.counts()).map((count) => count.staffName).toSet(), {'Demo Receptionist'});
    await expectLater(receptionist.check(2), throwsA(isA<ForbiddenFailure>()));
  });
}
