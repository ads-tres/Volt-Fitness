import '../../../../core/money/money.dart';
import '../../../../core/time/local_date.dart';

/// Where an invoice stands with its money. Overdue is apart from it: an
/// unpaid or part paid invoice after its due date.
enum DeskInvoiceStatus {
  open('open'),
  partPaid('part_paid'),
  paid('paid'),
  cancelled('cancelled'),
  unknown('');

  const DeskInvoiceStatus(this.api);

  final String api;

  /// Whether something is still owed on it.
  bool get isOwing => this == open || this == partPaid;
}

final class DeskInvoiceLine {
  const DeskInvoiceLine({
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

/// What the gym charged a member for besides plans, such as a locker (the
/// gym platform's ADR 0071).
final class DeskInvoice {
  const DeskInvoice({
    required this.id,
    required this.number,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
    required this.status,
    required this.overdue,
    required this.issuedOn,
    required this.lines,
    required this.total,
    required this.amountPaid,
    required this.balanceDue,
    this.dueOn,
    this.branchName,
    this.note,
    this.issuedBy,
    this.cancelReason,
    this.repeats = false,
  });

  final int id;

  /// As shown everywhere: `INV-7`.
  final String number;
  final int memberId;
  final String memberName;

  /// E.164, for dialing.
  final String memberPhone;
  final DeskInvoiceStatus status;
  final bool overdue;
  final LocalDate issuedOn;
  final LocalDate? dueOn;
  final List<DeskInvoiceLine> lines;
  final Money total;
  final Money amountPaid;
  final Money balanceDue;
  final String? branchName;
  final String? note;
  final String? issuedBy;
  final String? cancelReason;

  /// Raised by a repeating invoice (ADR 0072).
  final bool repeats;
}

/// Something on the gym's price list to put on an invoice.
final class DeskCharge {
  const DeskCharge({required this.id, required this.name, required this.price});

  final int id;
  final String name;
  final Money price;
}

/// A line of an invoice to raise: a charge from the price list at its price,
/// or anything else with what it is for and its price each.
final class NewInvoiceLine {
  const NewInvoiceLine.charge(int this.chargeId, {this.quantity = 1}) : description = null, unitPrice = null;

  const NewInvoiceLine.other({required String this.description, required Money this.unitPrice, this.quantity = 1})
    : chargeId = null;

  final int? chargeId;
  final String? description;
  final Money? unitPrice;
  final int quantity;
}

/// Which invoices to list. The API filters by one status at a time.
enum InvoiceFilter { overdue, open, partPaid, paid, all }
