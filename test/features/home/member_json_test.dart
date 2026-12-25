import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/money/agreed_parts.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/attendance/domain/visit.dart';
import 'package:gym_mobile/features/home/data/member_json.dart';
import 'package:gym_mobile/features/home/domain/dashboard.dart';
import 'package:gym_mobile/features/membership/domain/membership.dart';

void main() {
  Map<String, Object?> membership({required int balanceMinor, bool allBranches = true}) => {
    'id': 7,
    'plan': {'id': 2, 'name': 'Monthly'},
    'status': 'active',
    'starts_on': '2026-10-02',
    'ends_on': '2026-11-01',
    'balance_due': {'amount_minor': balanceMinor, 'currency': 'ETB', 'formatted': '…'},
    'valid_at_all_branches': allBranches,
    'branches': [
      {'id': 2, 'code': 'BOLE', 'name': 'Bole Branch', 'address': null},
    ],
    'visits_remaining': 4,
    'frozen_until': null,
  };

  test('reads the API\'s home screen: the membership, its balance and the latest check-ins', () {
    final dashboard = dashboardFromJson({
      'membership': membership(balanceMinor: 100000, allBranches: false),
      'next_membership': null,
      'recent_check_ins': [
        {
          'id': 5,
          'decision': 'deny',
          'reason_code': 'OUTSIDE_HOURS',
          'method': 'qr',
          'checked_in_at': '2026-10-14T06:05:00+03:00',
          'branch': {'id': 2, 'code': 'BOLE', 'name': 'Bole Branch', 'address': null},
        },
      ],
      'balance_due': {'amount_minor': 100000, 'currency': 'ETB', 'formatted': '…'},
    });

    expect(dashboard.membership?.planName, 'Monthly');
    expect(dashboard.membership?.visitsRemaining, 4);
    expect(dashboard.membership?.allowedBranches.single.name, 'Bole Branch');
    expect(dashboard.outstanding?.invoiceId, '7', reason: 'paid towards the membership');
    expect(dashboard.outstanding?.amount.amountMinor, 100000);
    expect(dashboard.recentVisits.single.result, VisitResult.denied);
    expect(dashboard.recentVisits.single.checkedInAt, DateTime.utc(2026, 10, 14, 3, 5));
  });

  test('nothing owed means no due card; all branches lists none; upcoming is pending', () {
    final dashboard = dashboardFromJson({'membership': membership(balanceMinor: 0), 'recent_check_ins': <Object?>[]});

    expect(dashboard.outstanding, isNull);
    expect(dashboard.membership?.allowedBranches, isEmpty);
    expect(membershipFromJson({...membership(balanceMinor: 0), 'status': 'upcoming'}).status, MembershipStatus.pending);
  });

  test('reads what is paid in parts, and the next part over everything', () {
    Map<String, Object?> etb(int birr) => {'amount_minor': birr * 100, 'currency': 'ETB', 'formatted': '…'};
    Dashboard withNext(Object? nextPart) => dashboardFromJson({
      'membership': {
        ...membership(balanceMinor: 100000),
        'due_now': etb(400),
        'parts': [
          {'number': 1, 'due_on': '2026-10-11', 'amount': etb(500), 'owed': etb(400), 'status': 'late'},
          {'number': 2, 'due_on': '2026-11-11', 'amount': etb(600), 'owed': etb(600), 'status': 'upcoming'},
        ],
      },
      'next_part': nextPart,
      'recent_check_ins': <Object?>[],
    });

    final dashboard = withNext({
      'for': '10 sessions',
      'membership_id': null,
      'training_pack_id': 605,
      'class_pass_id': null,
      'due_on': '2026-10-09',
      'owed': etb(1000),
      'status': 'late',
      'due_now': etb(2000),
    });
    expect(dashboard.outstanding!.amount.amountMinor, 100000);
    expect(dashboard.outstanding!.parts!.dueNow.amountMinor, 40000);
    expect(dashboard.outstanding!.parts!.parts, hasLength(2));
    final next = dashboard.nextPart!;
    expect([next.saleName, next.membershipId, next.trainingId, next.classPassId], ['10 sessions', null, '605', null]);
    expect(next.dueOn, const LocalDate(2026, 10, 9));
    expect(next.dueNow.amountMinor, 200000, reason: 'two parts are late on it');
    expect(next.status, PartStatus.late);
    expect(withNext(null).nextPart, isNull);
  });

  test('reads a change of plan from either side, and what is given back only then', () {
    Map<String, Object?> etb(int birr) => {'amount_minor': birr * 100, 'currency': 'ETB', 'formatted': '…'};
    Map<String, Object?> other(String name) => {
      'id': 8,
      'plan': {'id': 3, 'name': name},
      'starts_on': '2026-10-14',
      'ends_on': '2027-01-13',
    };
    final old = membershipFromJson({
      ...membership(balanceMinor: 0),
      'price': etb(1500),
      'amount_paid': etb(600),
      'changed_to': other('Quarterly'),
      'changed_from': null,
      'unused_value': etb(900),
      'left_to_refund': etb(50),
    });
    expect((old.changedToPlan, old.changedFromPlan), ('Quarterly', null));
    expect((old.charged?.amountMinor, old.leftToRefund?.amountMinor), (60000, 5000));

    final cancelled = membershipFromJson({
      ...membership(balanceMinor: 0),
      'price': etb(1500),
      'changed_to': null,
      'changed_from': other('Monthly'),
      'unused_value': null,
      'left_to_refund': etb(1500),
    });
    expect((cancelled.changedToPlan, cancelled.changedFromPlan), (null, 'Monthly'));
    expect((cancelled.charged?.amountMinor, cancelled.leftToRefund), (150000, null), reason: "a cancelled one's refund is the gym's call");
  });

  test('reads the freeze days and each freeze, and finds the one covering today or coming next', () {
    final frozen = membershipFromJson({
      ...membership(balanceMinor: 0),
      'freeze_days_allowed': 14,
      'freeze_days_left': 4,
      'freezes': [
        {'id': 3, 'starts_on': '2026-10-01', 'ends_on': '2026-10-03', 'days': 3},
        {'id': 9, 'starts_on': '2026-10-20', 'ends_on': '2026-10-26', 'days': 7},
      ],
    });

    expect(frozen.freezeDaysAllowed, 14);
    expect(frozen.freezeDaysLeft, 4);
    expect(frozen.canFreeze, isTrue);
    expect(frozen.freezes.map((freeze) => freeze.id), ['3', '9']);
    final next = frozen.currentOrNextFreeze(const LocalDate(2026, 10, 14));
    expect(next?.id, '9');
    expect(next?.days, 7);
    expect(next?.hasStarted(const LocalDate(2026, 10, 14)), isFalse);
    expect(frozen.currentOrNextFreeze(const LocalDate(2026, 10, 27)), isNull);
  });

  test('no freeze days left, an expired plan, or an older response without the fields can\'t freeze', () {
    expect(membershipFromJson({...membership(balanceMinor: 0), 'freeze_days_left': 0}).canFreeze, isFalse);
    expect(
      membershipFromJson({...membership(balanceMinor: 0), 'status': 'expired', 'freeze_days_left': 7}).canFreeze,
      isFalse,
    );
    final older = membershipFromJson(membership(balanceMinor: 0));
    expect(older.canFreeze, isFalse);
    expect(older.freezes, isEmpty);
  });
}
