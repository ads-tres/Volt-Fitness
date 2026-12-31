import '../../../../core/money/money.dart';
import '../../../../core/time/local_date.dart';

typedef CashPerson = ({int id, String name});

/// Where a handover stands (the gym platform's ADR 0070).
enum HandoverStatus {
  /// Handed to a person who hasn't confirmed it.
  waiting('waiting'),
  confirmed('confirmed'),
  banked('banked'),
  cancelled('cancelled'),

  /// One a newer API may add.
  unknown('');

  const HandoverStatus(this.api);

  final String api;
}

/// Cash taken out of a staff member's drawer and handed to someone or
/// banked. It comes off the giver's next count at the branch.
final class CashHandover {
  const CashHandover({
    required this.id,
    required this.status,
    required this.amount,
    required this.branchName,
    required this.from,
    required this.handedAt,
    required this.counted,
    this.to,
    this.bankReference,
    this.slipUrl,
    this.note,
    this.confirmedAt,
    this.cancelReason,
    this.isLate = false,
  });

  final int id;
  final HandoverStatus status;
  final Money amount;
  final String branchName;
  final CashPerson from;

  /// Null when it was banked.
  final CashPerson? to;
  final String? bankReference;

  /// The deposit slip, a link that works for a few minutes; never stored.
  final String? slipUrl;
  final String? note;

  /// In UTC.
  final DateTime handedAt;
  final DateTime? confirmedAt;
  final String? cancelReason;

  /// In a closed count of the giver's.
  final bool counted;

  /// Not confirmed within a day.
  final bool isLate;

  /// The API cancels one until it is confirmed or counted.
  bool get canCancel => !counted && (status == HandoverStatus.waiting || status == HandoverStatus.banked);
}

/// A cash expense of the gym (the gym platform's ADR 0047).
final class CashExpense {
  const CashExpense({
    required this.id,
    required this.category,
    required this.amount,
    required this.paidOn,
    required this.fromDrawer,
    this.branchName,
    this.payee,
    this.note,
    this.receiptUrl,
    this.recordedBy,
    this.voidReason,
    this.voided = false,
    this.isStaffPay = false,
  });

  final int id;
  final String category;
  final Money amount;
  final LocalDate paidOn;

  /// Paid from the drawer of who recorded it, so it comes off their count.
  final bool fromDrawer;

  /// Null for the whole gym.
  final String? branchName;
  final String? payee;
  final String? note;

  /// The receipt, a link that works for a few minutes; never stored.
  final String? receiptUrl;

  /// Null for a repeating expense, which records itself.
  final String? recordedBy;
  final bool voided;
  final String? voidReason;

  /// Recorded by marking someone's pay as paid (the gym platform's ADR
  /// 0080), so it is only undone there.
  final bool isStaffPay;
}

/// Who cash can be handed to, and whether that is everyone who takes it.
/// The API lists the staff only to owners and managers; the others find who
/// was handed cash before.
typedef CashRecipients = ({List<CashPerson> people, bool isEveryone});
