import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/money/agreed_parts.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/numbers/data/numbers_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/agreements_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';
import 'package:gym_mobile/staff/features/scan/data/check_in_repository.dart';
import 'package:gym_mobile/staff/features/scan/domain/desk_check_in.dart';

import '../support/test_doubles.dart';

/// Paying in parts at the desk (the gym platform's ADR 0077), against a stub
/// for what is sent and the desk's fake for the API's rules.
void main() {
  const today = LocalDate(2026, 10, 14);
  Money etb(int birr) => Money(birr * 100, 'ETB');

  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    FakeFrontDesk? backend,
    String phone = FakeFrontDesk.staffPhone,
    String role = 'owner',
  }) async {
    final container = ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: backend ?? FakeFrontDesk(latency: Duration.zero, now: () => testNow),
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

  Future<String?> refusal(Future<void> Function() call) async {
    try {
      await call();
    } on ValidationFailure catch (failure) {
      return failure.fieldErrors.values.first.first;
    }
    return null;
  }

  group('suggested parts', () {
    const limits = (mostParts: 3, mostDays: 30);
    List<(String, int)> suggest(int count, {int owed = 1000, LocalDate? firstAgreedOn, PartsLimits limits = limits}) =>
        [
          for (final part in suggestParts(etb(owed), count, today: today, limits: limits, firstAgreedOn: firstAgreedOn))
            (part.dueOn.toIso(), part.amount.amountMinor),
        ];

    test('are equal in whole birr, the first taking the rest, over the days the limits give', () {
      expect(suggest(3), [('2026-10-14', 33400), ('2026-10-29', 33300), ('2026-11-13', 33300)]);
      expect(suggest(2), [('2026-10-14', 50000), ('2026-11-13', 50000)]);
      expect(suggest(1), [('2026-11-13', 100000)]);
    });

    test('are a month apart when there are more than the limits have room for', () {
      expect(suggest(4).map((part) => part.$1), ['2026-10-14', '2026-11-13', '2026-12-13', '2027-01-12']);
      // 20 of the 30 days are gone since parts were first agreed.
      const first = LocalDate(2026, 9, 24);
      expect(suggest(3, firstAgreedOn: first).map((part) => part.$1), ['2026-10-14', '2026-10-19', '2026-10-24']);
      const longAgo = LocalDate(2026, 5, 1);
      expect(suggest(2, firstAgreedOn: longAgo).map((part) => part.$1), ['2026-10-14', '2026-11-13']);
      expect(suggest(1, firstAgreedOn: longAgo).single.$1, '2026-11-13');
    });

    test('always add up, even less than a birr each', () {
      expect(
        suggestParts(const Money(100, 'ETB'), 3, today: today, limits: limits).map((part) => part.amount.amountMinor),
        [34, 33, 33],
      );
    });
  });

  test('sends the parts and the note, ends with a reason, and reads the limits', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': request.path.endsWith('settings')
            ? {
                'pay_in_parts': {'most_parts': 0, 'most_days': 14},
              }
            : <String, Object?>{},
      }),
    );
    final agreements = (await desk(adapter: adapter)).read(agreementsRepositoryProvider);
    expect(await agreements.limits(), (mostParts: 0, mostDays: 14));
    await agreements.agree(DueKind.training, 601, [
      (dueOn: today, amount: etb(500)),
      (dueOn: const LocalDate(2026, 11, 1), amount: const Money(50050, 'ETB')),
    ], note: ' After payday ');
    await agreements.agree(DueKind.membership, 101, [(dueOn: today, amount: etb(500))]);
    await agreements.end(DueKind.classPass, 51, reason: ' Paid at once ');
    expect(
      [for (final request in adapter.requests) '${request.path.split('demo-gym').last} ${request.data}'],
      [
        '/settings null',
        '/training-packs/601/agreement {parts: [{due_on: 2026-10-14, amount: 500.00}, '
            '{due_on: 2026-11-01, amount: 500.50}], note: After payday}',
        '/memberships/101/agreement {parts: [{due_on: 2026-10-14, amount: 500.00}]}',
        '/class-passes/51/agreement/end {reason: Paid at once}',
      ],
    );
  });

  test('what is owed comes with its parts, who agreed them, and what to ask for', () async {
    final payments = (await desk()).read(deskPaymentsRepositoryProvider);
    final owing = await payments.owing(4);
    final pass = owing.singleWhere((due) => due.kind == DueKind.classPass);
    expect(pass.partPaid, isTrue);
    expect(pass.balanceDue, etb(600));
    expect(pass.dueNow, etb(300));
    expect(pass.parts!.parts.map((part) => part.status), [PartStatus.late, PartStatus.upcoming]);
    expect(pass.agreement!.agreedBy, 'Demo Owner');
    expect(pass.agreement!.note, 'Pays after payday.');
    final training = owing.singleWhere((due) => due.kind == DueKind.training);
    expect(training.parts, isNull);
    expect(training.agreement, isNull);
    expect(training.dueNow, etb(2000), reason: 'everything, without parts');
  });

  test('a check-in says what is late, on what, and takes payment there; trainers are not told', () async {
    final checkIn = await (await desk()).read(checkInRepositoryProvider).atDesk(4);
    expect(checkIn.letIn, isTrue);
    expect(checkIn.hasToPay, isTrue);
    final late = checkIn.late.single;
    expect(late.saleName, '5 classes');
    expect(late.amount, etb(300));
    expect(late.dueOn, const LocalDate(2026, 10, 11));
    expect(late.payFor, (DueKind.classPass, 51));

    final trainers = await (await desk(
      phone: FakeFrontDesk.trainerPhone,
      role: 'trainer',
    )).read(checkInRepositoryProvider).atDesk(4);
    expect(trainers.late, isEmpty);
  });

  test('a check-in from an API without parts is late with nothing', () {
    final checkIn = deskCheckInFromJson({'id': 1, 'decision': 'allow', 'checked_in_at': '2026-10-14T06:05:00Z'});
    expect(checkIn.late, isEmpty);
    expect(checkIn.hasToPay, isFalse);
  });

  test('the numbers count sales with a late part, until it is paid', () async {
    final container = await desk();
    final numbers = container.read(numbersRepositoryProvider);
    Future<(int, Money)> late() async {
      final money = (await numbers.load(from: today, to: today)).money!;
      return (money.lateParts!.count, money.lateParts!.amount);
    }

    expect(await late(), (1, etb(300)));
    await container
        .read(deskPaymentsRepositoryProvider)
        .record(DueKind.classPass, 51, amount: etb(300), method: DeskPaymentMethod.cash);
    expect(await late(), (0, etb(0)));
  });

  group('the rules', () {
    PartToAgree part(int days, int birr) => (dueOn: today.addDays(days), amount: etb(birr));

    test('parts add up to what is owed, in order, from today', () async {
      final agreements = (await desk()).read(agreementsRepositoryProvider);
      Future<String?> agree(List<PartToAgree> parts, {int id = 601}) =>
          refusal(() => agreements.agree(DueKind.training, id, parts));
      expect(
        await agree([part(0, 1000), part(30, 900)]),
        'The parts add up to 1,900.00 ETB, but 2,000.00 ETB is owed.',
      );
      expect(await agree([part(30, 1000), part(30, 1000)]), 'Each part is due after the one before it.');
      expect(await agree([part(-1, 1000), part(30, 1000)]), "A part can't be due before today.");
      expect(await agree([part(0, 100)], id: 602), 'Nothing is owed on this.');
      // One is enough once something is paid, and owners may agree longer.
      expect(await agree([part(90, 2000)]), isNull);
      expect(await agree([for (var i = 0; i < 4; i++) part(i * 30, 500)]), isNull);
    });

    test('a receptionist keeps to the limits, and leaves a late part to owners', () async {
      final agreements = (await desk(
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(agreementsRepositoryProvider);
      Future<String?> agree(List<PartToAgree> parts) => refusal(() => agreements.agree(DueKind.training, 601, parts));
      expect(
        await agree([for (var i = 0; i < 4; i++) part(i, 500)]),
        'You can agree 3 parts at most. Ask an owner or manager for more.',
      );
      expect(
        await agree([part(0, 1000), part(31, 1000)]),
        'The last part can be due on 13 Nov 2026 at the latest. Ask an owner or manager for longer.',
      );
      expect(await agree([part(0, 1000), part(30, 1000)]), isNull);
      expect(
        await refusal(() => agreements.agree(DueKind.classPass, 51, [part(0, 600)])),
        'A part is late, so only an owner or manager can agree new dates.',
      );
    });
  });
}
