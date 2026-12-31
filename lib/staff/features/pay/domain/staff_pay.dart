import '../../../../core/money/money.dart';
import '../../../../core/time/local_date.dart';
import '../../shifts/domain/shifts.dart';

/// Where someone's pay for a month stands (the gym platform's ADR 0080).
enum PayStatus {
  /// Still being prepared, in the staff panel; an owner may approve it all
  /// the same.
  preparing,

  /// Sent to the owners to approve.
  waiting,

  /// Its amounts are fixed, and it can be paid.
  approved,
  paid,

  /// One a newer API adds: nothing can be done with it here.
  unknown;

  static PayStatus of(String? name) =>
      values.where((status) => status != unknown && status.name == name).firstOrNull ?? unknown;

  /// Whether an owner may approve it.
  bool get isOpen => this == preparing || this == waiting;
}

/// What someone's pay is worked out on. What a trainer earned for sessions
/// comes on top, or is all they are paid.
enum PayBasis {
  monthly,
  hourly,
  sessions,
  none;

  static PayBasis of(String? name) => values.where((basis) => basis.name == name).firstOrNull ?? none;
}

/// A salary or an hourly rate, with the amount.
typedef PayTerms = ({PayBasis basis, Money? rate});

/// The figures a line comes from, such as minutes, as the API sends them.
/// Those the app doesn't know are left alone.
final class PayDetails {
  const PayDetails([this._figures = const {}]);

  final Map<String, dynamic> _figures;

  int number(String name) => switch (_figures[name]) {
    final int number => number,
    final String text => int.tryParse(text) ?? 0,
    _ => 0,
  };

  /// The first day of the month the line is about, for what is carried over
  /// from the month before.
  LocalDate? get month => switch (_figures['month']) {
    final String day when RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day) => LocalDate.parse(day),
    _ => null,
  };
}

/// One line of someone's pay that counts, below zero when it is taken off.
final class PayLine {
  const PayLine({required this.kind, required this.amount, this.note, this.details = const PayDetails()});

  /// As the API names it, such as `salary`; more kinds may come.
  final String kind;
  final Money amount;

  /// Why, or what an allowance is called.
  final String? note;
  final PayDetails details;
}

/// An amount the month's hours or an advance suggest. It counts once
/// someone accepts or changes it, in the staff panel.
final class PaySuggestion {
  const PaySuggestion({
    required this.kind,
    required this.amount,
    this.decided,
    this.changedSinceDecided = false,
    this.details = const PayDetails(),
  });

  final String kind;
  final Money amount;

  /// The amount that counts, zero when it was left out, or null while
  /// nobody has decided.
  final Money? decided;

  /// Someone had decided, but what it comes from changed since.
  final bool changedSinceDecided;
  final PayDetails details;

  bool get isToDecide => decided == null;
  bool get isLeftOut => decided?.amountMinor == 0;
}

/// What a month comes to: everything earned, what is taken off, as an
/// amount above zero, and what is left to pay.
typedef PaySums = ({Money earned, Money takenOff, Money net});

/// One person's pay for a month, and what to look at before approving it.
final class PersonPay {
  const PersonPay({
    required this.person,
    required this.status,
    required this.terms,
    required this.sums,
    this.isArchived = false,
    this.toDecide = 0,
    this.clockOutsToCheck = 0,
    this.needsAgreement = false,
    this.salaryExpenses,
  });

  final ShiftPerson person;

  /// They left; their last month is still paid.
  final bool isArchived;
  final PayStatus status;
  final PayTerms terms;
  final PaySums sums;

  /// Suggestions nobody has decided, which don't count yet.
  final int toDecide;

  /// Clock-outs nobody has checked, so the hours may still change.
  final int clockOutsToCheck;

  /// The gym takes more than a third off, which needs the person's written
  /// agreement.
  final bool needsAgreement;

  /// What Salaries expenses of the month already name them for.
  final Money? salaryExpenses;

  /// Why the API would refuse to approve it whatever is ticked, or null.
  PayBlock? get block => switch (sums) {
    (earned: Money(amountMinor: 0), takenOff: Money(amountMinor: 0), net: _) => PayBlock.nothing,
    (earned: _, takenOff: _, net: Money(:final amountMinor)) when amountMinor < 0 => PayBlock.tooMuchTakenOff,
    _ => null,
  };
}

enum PayBlock { nothing, tooMuchTakenOff }

/// Who did something to the pay and when.
typedef PayStep = ({String by, DateTime at});

/// When and how it was paid. Without a method, nothing was left to pay out.
typedef PaidHow = ({LocalDate on, String? method, String? reference});

/// One person's month in full: what counts, what is only suggested, and who
/// sent and approved it, and how it was paid.
final class PersonPayInFull {
  const PersonPayInFull({
    required this.pay,
    required this.lines,
    this.suggestions = const [],
    this.agreedInWriting = false,
    this.sent,
    this.approved,
    this.paid,
  });

  final PersonPay pay;
  final List<PayLine> lines;

  /// None once it is approved.
  final List<PaySuggestion> suggestions;
  final bool agreedInWriting;
  final PayStep? sent;
  final PayStep? approved;
  final PaidHow? paid;
}

/// Everyone's pay for a month, by name.
final class MonthOfPay {
  const MonthOfPay({
    required this.sums,
    required this.people,
    this.notSet = const [],
    this.incomeTax,
    this.pension,
    this.gymPension,
  });

  /// Of those listed.
  final PaySums sums;
  final List<PersonPay> people;

  /// Who works here with no pay set.
  final List<ShiftPerson> notSet;

  /// What the gym owes the tax office and the pension fund for them, null
  /// when nothing.
  final Money? incomeTax;
  final Money? pension;

  /// The gym's own part of the pension, on top of the pay.
  final Money? gymPension;

  int count(Set<PayStatus> statuses) => people.where((each) => statuses.contains(each.status)).length;
}

/// A month the staff member was paid for.
final class Payslip {
  const Payslip({
    required this.id,
    required this.month,
    required this.terms,
    required this.sums,
    required this.lines,
    this.paid,
  });

  final int id;

  /// Its first day.
  final LocalDate month;
  final PayTerms terms;
  final PaySums sums;
  final List<PayLine> lines;
  final PaidHow? paid;
}

/// Their own pay: the months paid, newest first, and what is left to give
/// back of their advances, or null when nothing.
typedef MyPay = ({Money? advanceLeft, List<Payslip> payslips});

/// The bank account someone's pay goes to (ADR 0086).
final class PayAccount {
  const PayAccount({
    required this.id,
    required this.bankName,
    required this.holderName,
    required this.number,
    required this.enteredBy,
    required this.enteredAt,
    this.refuseReason,
  });

  final int id;
  final String bankName;
  final String holderName;
  final String number;
  final String enteredBy;
  final DateTime enteredAt;
  final String? refuseReason;
}

/// A bank to choose, by its name in the reader's language.
typedef Bank = ({String value, String name});

/// Their own accounts: the one pay goes to, one that waits for an owner, and
/// the last one refused; and the banks to choose from.
typedef MyPayAccounts = ({PayAccount? inUse, PayAccount? waiting, PayAccount? refused, List<Bank> banks});

/// An account for an owner to confirm or refuse, and the one it would
/// replace.
typedef AccountToConfirm = ({PayAccount account, ShiftPerson person, PayAccount? inUse});
