import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';

/// A plan the member can buy or renew at the selected gym. The price shown
/// is the API's; the API charges what it calculates, not what the app sent.
final class Plan {
  const Plan({
    required this.id,
    required this.name,
    required this.durationDays,
    required this.price,
    this.photoUrl,
    this.yourPrice,
    this.discountName,
    this.discountFromCode = false,
    this.priceWithCode,
  });

  final String id;
  final String name;
  final int durationDays;

  /// The plan's list price.
  final Money price;
  final String? photoUrl;

  /// What this member pays, when less than [price]: through their discount
  /// group (such as Student) or the promo code applied, whichever is better.
  final Money? yourPrice;

  /// "Student", or the code, when [yourPrice] is set.
  final String? discountName;

  /// Whether [yourPrice] comes from the promo code, so buying sends it.
  final bool discountFromCode;

  /// The price with the promo code applied, when it covers this plan.
  final Money? priceWithCode;

  /// What buying it charges.
  Money get pays => yourPrice ?? price;
}

/// What a promo code is used on (ADR 0058).
enum PromoKind { plans, training, classPasses }

/// A promo code the gym gave this member alone (ADR 0061), that they can
/// still use: typed or tapped like any code.
final class MemberPromoCode {
  const MemberPromoCode({
    required this.id,
    required this.code,
    required this.discount,
    this.endsOn,
    this.coversPlans = true,
    this.coversTraining = false,
    this.coversClassPasses = false,
  });

  final String id;
  final String code;

  /// As staff typed it: "15%", or an amount off such as "200".
  final String discount;
  final LocalDate? endsOn;
  final bool coversPlans;

  /// Covers all training, or some packages.
  final bool coversTraining;
  final bool coversClassPasses;

  bool covers(PromoKind kind) => switch (kind) {
    PromoKind.plans => coversPlans,
    PromoKind.training => coversTraining,
    PromoKind.classPasses => coversClassPasses,
  };

  bool get isPercent => discount.trim().endsWith('%');
}

enum InvoiceStatus { open, paid, voided, unknown }

final class InvoiceLine {
  const InvoiceLine({required this.description, required this.amount});

  final String description;
  final Money amount;
}

/// Proof of a payment Chapa confirmed and the API verified.
final class Receipt {
  const Receipt({required this.number, required this.paidAt, this.method, this.reference, this.url});

  final String number;
  final DateTime paidAt;

  /// The way the member paid, such as `telebirr` or `cbebirr`.
  final String? method;

  /// Chapa's reference, for the gym to look the payment up.
  final String? reference;

  /// A printable copy, when the API offers one.
  final String? url;
}

/// Money moved from one plan to another when the member changed plans (the
/// API's ADR 0078): off the old plan, or onto the new one. Nothing was paid.
typedef MovedMoney = ({String planName, bool offTheOldPlan});

final class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.description,
    required this.total,
    required this.status,
    required this.issuedOn,
    this.dueOn,
    this.lines = const [],
    this.receipt,
    this.moved,
  });

  final String id;
  final String number;
  final String description;
  final Money total;
  final InvoiceStatus status;
  final LocalDate issuedOn;
  final LocalDate? dueOn;
  final List<InvoiceLine> lines;

  /// Set once the invoice is paid.
  final Receipt? receipt;

  /// Set when it is no payment, but money moved between plans.
  final MovedMoney? moved;
}

enum MemberInvoiceStatus { open, partPaid, paid, cancelled, unknown }

final class MemberInvoiceLine {
  const MemberInvoiceLine({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
  });

  final String description;
  final int quantity;
  final Money unitPrice;
  final Money amount;
}

/// What the gym charges the member for besides plans, training and passes,
/// such as a locker or a lost key (`GET /me/gyms/{gym}/invoices`, the API's
/// ADR 0071). Staff raise it; the member pays it at the desk or in the app.
///
/// Not an [Invoice], which is the app's older name for a receipt.
final class MemberInvoice {
  const MemberInvoice({
    required this.id,
    required this.number,
    required this.status,
    required this.issuedOn,
    required this.total,
    required this.amountPaid,
    required this.balanceDue,
    this.dueOn,
    this.overdue = false,
    this.branchName,
    this.lines = const [],
    this.note,
    this.repeating = false,
  });

  final String id;

  /// Such as `INV-7`.
  final String number;
  final MemberInvoiceStatus status;
  final LocalDate issuedOn;
  final LocalDate? dueOn;

  /// Still owed on after [dueOn], as the API decides it.
  final bool overdue;
  final String? branchName;
  final List<MemberInvoiceLine> lines;

  /// What staff wrote on it for the member.
  final String? note;
  final Money total;
  final Money amountPaid;
  final Money balanceDue;

  /// Raised by a monthly or weekly repeat (ADR 0072).
  final bool repeating;

  /// The first line, or the number when there are none, to name it in a list.
  String get title => switch (lines) {
    [final line] => line.description,
    [final line, ...] => '${line.description} +${lines.length - 1}',
    [] => number,
  };

  /// Something is still owed on it, so the member can pay it in the app.
  bool get canPay =>
      balanceDue.amountMinor > 0 && (status == MemberInvoiceStatus.open || status == MemberInvoiceStatus.partPaid);
}

/// What the member still owes, for the home screen to point at. The API
/// keeps the balance on the membership, so [invoiceId] is the membership to
/// pay towards, and [number] names its plan.
final class OutstandingInvoice {
  const OutstandingInvoice({required this.invoiceId, required this.amount, this.number, this.dueOn, this.parts});

  final String invoiceId;
  final Money amount;
  final String? number;
  final LocalDate? dueOn;

  /// How they agreed to pay it in parts, or null.
  final AgreedParts? parts;
}

/// How much of what is owed to pay, once it is paid in parts (the API's ADR
/// 0077).
enum PayWhat {
  dueNow('due_now'),
  all('all');

  const PayWhat(this.api);

  final String api;
}

/// The first part the member has still to pay, over everything they pay in
/// parts: a membership, training or a class pass, one of them.
final class NextPart {
  const NextPart({
    required this.saleName,
    required this.dueOn,
    required this.dueNow,
    required this.status,
    this.membershipId,
    this.trainingId,
    this.classPassId,
  });

  final String saleName;
  final LocalDate dueOn;

  /// What to pay on that sale today, which may be more than this part.
  final Money dueNow;
  final PartStatus status;
  final String? membershipId;
  final String? trainingId;
  final String? classPassId;
}

enum PaymentStatus {
  pending,
  processing,
  succeeded,
  failed,
  expired,
  cancelled,
  unknown;

  /// Nothing more will happen to the attempt.
  bool get isFinal => this == succeeded || this == failed || this == expired || this == cancelled;
}

/// One try at paying through Chapa. Its status comes from the API, which
/// hears from Chapa and verifies the payment; the app never decides it.
final class PaymentAttempt {
  const PaymentAttempt({
    required this.id,
    required this.status,
    required this.amount,
    required this.checkoutUrl,
    this.returnUrl,
    this.invoiceId,
    this.memberInvoiceId,
    this.trainingId,
    this.forTraining = false,
    this.classPassId,
    this.forClassPass = false,
    this.failureReason,
  });

  final String id;
  final PaymentStatus status;
  final Money amount;

  /// Chapa's hosted checkout page.
  final String checkoutUrl;

  /// Where Chapa sends the member after paying (the API's return page). The
  /// app watches for it to close the checkout; reaching it proves nothing
  /// about the payment. Without one, the member closes the checkout.
  final String? returnUrl;

  /// The receipt, once the payment is in.
  final String? invoiceId;

  /// The [MemberInvoice] it pays, when it pays one (the link's `invoice_id`).
  final String? memberInvoiceId;

  /// The training it pays for, or the training bought once paid
  /// (`training_pack_id`).
  final String? trainingId;

  /// Buys or pays for training, not a plan (ADR 0053).
  final bool forTraining;

  /// The class pass it pays for, or the one bought once paid
  /// (`class_pass_id`).
  final String? classPassId;

  /// Buys or pays for a class pass (ADR 0057).
  final bool forClassPass;

  /// Pays for a plan or what a membership owes, so its dates may change.
  bool get forMembership => memberInvoiceId == null && !forTraining && !forClassPass;
  final String? failureReason;
}
