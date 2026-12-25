import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/money/agreed_parts.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/time/local_date.dart';

/// What is paid in parts, as both APIs send it (the gym platform's ADR 0077).
void main() {
  Map<String, Object?> money(int minor) => {'amount_minor': minor, 'currency': 'ETB', 'formatted': '…'};
  Map<String, Object?> part(int number, String dueOn, int amount, int owed, String status) => {
    'number': number,
    'due_on': dueOn,
    'amount': money(amount),
    'owed': money(owed),
    'status': status,
  };

  test('reads each part, what is due now, what is late and the next part', () {
    final agreed = agreedPartsFromJson({
      'due_now': money(150000),
      'parts': [
        part(1, '2026-09-10', 100000, 0, 'paid'),
        part(2, '2026-10-10', 100000, 50000, 'late'),
        part(3, '2026-10-14', 100000, 100000, 'due_today'),
        part(4, '2026-11-10', 100000, 100000, 'upcoming'),
        part(5, '2026-12-10', 100000, 100000, 'written_off'),
      ],
    })!;
    expect(agreed.parts.map((part) => part.status), [
      PartStatus.paid,
      PartStatus.late,
      PartStatus.dueToday,
      PartStatus.upcoming,
      // One a newer API may add.
      PartStatus.unknown,
    ]);
    expect(agreed.dueNow, const Money(150000, 'ETB'));
    expect(agreed.isLate, isTrue);
    expect(agreed.lateAmount, const Money(50000, 'ETB'));
    expect(agreed.next!.dueOn, const LocalDate(2026, 10, 10));
    expect(agreed.next!.owed, const Money(50000, 'ETB'));
  });

  test('there are none without parts, for a trainer, or from an API without them', () {
    expect(agreedPartsFromJson({'due_now': money(150000), 'parts': <Object?>[]}), isNull);
    expect(agreedPartsFromJson({'due_now': null, 'parts': null}), isNull);
    expect(agreedPartsFromJson({'balance_due': money(150000)}), isNull);
  });

  test('once all are paid none is next', () {
    final agreed = agreedPartsFromJson({
      'due_now': money(0),
      'parts': [part(1, '2026-09-10', 100000, 0, 'paid')],
    })!;
    expect(agreed.next, isNull);
    expect(agreed.isLate, isFalse);
  });
}
