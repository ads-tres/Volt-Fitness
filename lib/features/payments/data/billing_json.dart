import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/network/json.dart';
import '../../../core/time/local_date.dart';
import '../domain/billing.dart';

/// A plan the member can buy (`GET /me/gyms/{gym}/plans`). The API gives the
/// dates it would run if bought now; its length is counted from those, both
/// days included.
Plan planFromJson(Map<String, dynamic> json) => Plan(
  id: '${json.field<Object>('id')}',
  name: json.field<String>('name'),
  durationDays:
      LocalDate.parse(json.field<String>('starts_on')).daysUntil(LocalDate.parse(json.field<String>('ends_on'))) + 1,
  price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
  yourPrice: _money(json.optional<Map<String, dynamic>>('your_price')),
  discountName: json.optional<Map<String, dynamic>>('your_discount')?.optional<String>('name'),
  discountFromCode: json.optional<Map<String, dynamic>>('your_discount')?.optional<String>('source') == 'promo_code',
  priceWithCode: _money(json.optional<Map<String, dynamic>>('price_with_code')),
);

Money? _money(Map<String, dynamic>? json) => json == null ? null : Money.fromJson(json);

/// A receipt (`GET /me/gyms/{gym}/payments`), shown as a paid invoice for the
/// plan of its membership, or the training it paid for. A voided receipt
/// shows as void.
Invoice invoiceFromJson(Map<String, dynamic> json) {
  final amount = Money.fromJson(json.field<Map<String, dynamic>>('amount'));
  final planName = json.optional<Map<String, dynamic>>('membership')?.optional<Map<String, dynamic>>('plan')?.optional<String>('name');
  // A payment is for a membership, for training (the API's ADR 0052), a
  // class pass (0057), an invoice (0071) or the desk shop (0073).
  final trainingName = json
      .optional<Map<String, dynamic>>('training_pack')
      ?.optional<Map<String, dynamic>>('package')
      ?.optional<String>('name');
  final otherName =
      trainingName ??
      json.optional<Map<String, dynamic>>('class_pass')?.optional<String>('name') ??
      switch (json.optional<Map<String, dynamic>>('invoice')?.optional<String>('number')) {
        final number? => 'Invoice $number',
        null => null,
      } ??
      switch (json.optional<Map<String, dynamic>>('shop_sale')?.optional<String>('number')) {
        final number? => 'Shop $number',
        null => null,
      };
  final description = switch ((planName, otherName, json.optional<String>('type'))) {
    (final name?, _, 'refund') => '$name refund',
    (final name?, _, _) => '$name plan',
    (null, final other?, 'refund') => '$other refund',
    (null, final other?, _) => other,
    (null, null, _) => 'Receipt ${json.numberText('receipt_number')}',
  };
  final paidOn = LocalDate.parse(json.field<String>('paid_on'));
  return Invoice(
    id: '${json.field<Object>('id')}',
    number: json.numberText('receipt_number'),
    description: description,
    total: amount,
    status: json.optional<bool>('voided') == true ? InvoiceStatus.voided : InvoiceStatus.paid,
    issuedOn: paidOn,
    lines: [InvoiceLine(description: description, amount: amount)],
    receipt: Receipt(
      number: json.numberText('receipt_number'),
      paidAt: DateTime(paidOn.year, paidOn.month, paidOn.day),
      method: json.optional<String>('method'),
      reference: json.optional<String>('reference'),
    ),
    moved: json.optional<String>('method') == 'plan_change' && planName != null
        ? (planName: planName, offTheOldPlan: json.optional<String>('type') == 'refund')
        : null,
  );
}

/// What is owed on [membership], or null when nothing is.
OutstandingInvoice? outstandingFromMembership(Map<String, dynamic>? membership) {
  if (membership == null) return null;
  final balance = switch (membership.optional<Map<String, dynamic>>('balance_due')) {
    final json? => Money.fromJson(json),
    null => null,
  };
  if (balance == null || balance.amountMinor <= 0) return null;
  return OutstandingInvoice(
    invoiceId: '${membership.field<Object>('id')}',
    amount: balance,
    number: membership.optional<Map<String, dynamic>>('plan')?.optional<String>('name'),
    parts: agreedPartsFromJson(membership),
  );
}

/// The dashboard's `next_part`, or null when nothing is paid in parts.
NextPart? nextPartFromJson(Map<String, dynamic>? json) {
  if (json == null) return null;
  String? id(String key) => switch (json[key]) {
    final Object id => '$id',
    null => null,
  };
  return NextPart(
    saleName: json.optional<String>('for') ?? '',
    dueOn: LocalDate.parse(json.field<String>('due_on')),
    dueNow: Money.fromJson(json.field<Map<String, dynamic>>('due_now')),
    status: PartStatus.of(json.optional<String>('status')),
    membershipId: id('membership_id'),
    trainingId: id('training_pack_id'),
    classPassId: id('class_pass_id'),
  );
}

/// A payment link (`/me/gyms/{gym}/payment-links/{id}`): the attempt to pay
/// through Chapa. `paid` succeeded; `cancelled` and `refund_needed` (paid
/// after the membership changed, so the gym refunds it) won't go through.
PaymentAttempt paymentAttemptFromJson(Map<String, dynamic> json) => PaymentAttempt(
  id: '${json.field<Object>('id')}',
  status: switch (json.optional<String>('status')) {
    'pending' => PaymentStatus.pending,
    'paid' => PaymentStatus.succeeded,
    'cancelled' => PaymentStatus.cancelled,
    'refund_needed' => PaymentStatus.failed,
    _ => PaymentStatus.unknown,
  },
  amount: Money.fromJson(json.field<Map<String, dynamic>>('amount')),
  checkoutUrl: json.optional<String>('checkout_url') ?? '',
  returnUrl: json.optional<String>('return_url'),
  invoiceId: switch (json.optional<Map<String, dynamic>>('payment')?['id']) {
    final Object id => '$id',
    null => null,
  },
  memberInvoiceId: switch (json['invoice_id']) {
    final Object id => '$id',
    null => null,
  },
  trainingId: switch (json['training_pack_id']) {
    final Object id => '$id',
    null => null,
  },
  forTraining: json['training_pack_id'] != null || json['training_package'] != null,
  classPassId: switch (json['class_pass_id']) {
    final Object id => '$id',
    null => null,
  },
  forClassPass: json['class_pass_id'] != null || json['class_pass_type'] != null,
);

/// An invoice the gym raised to the member (`GET /me/gyms/{gym}/invoices`,
/// ADR 0071). Unknown statuses read as `unknown`, so the API can add some.
MemberInvoice memberInvoiceFromJson(Map<String, dynamic> json) => MemberInvoice(
  id: '${json.field<Object>('id')}',
  number: json.field<String>('number'),
  status: switch (json.optional<String>('status')) {
    'open' => MemberInvoiceStatus.open,
    'part_paid' => MemberInvoiceStatus.partPaid,
    'paid' => MemberInvoiceStatus.paid,
    'cancelled' => MemberInvoiceStatus.cancelled,
    // `cancelled` is true, or the staff API's `{"at", "reason"}`.
    _ => switch (json['cancelled']) {
      null || false => MemberInvoiceStatus.unknown,
      _ => MemberInvoiceStatus.cancelled,
    },
  },
  issuedOn: LocalDate.parse(json.field<String>('issued_on')),
  dueOn: switch (json.optional<String>('due_on')) {
    final date? => LocalDate.parse(date),
    null => null,
  },
  overdue: json.optional<bool>('overdue') ?? false,
  branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
  lines: [
    for (final line in json.objects('lines'))
      MemberInvoiceLine(
        description: line.field<String>('description'),
        quantity: line.optional<int>('quantity') ?? 1,
        unitPrice: Money.fromJson(line.field<Map<String, dynamic>>('unit_price')),
        amount: Money.fromJson(line.field<Map<String, dynamic>>('amount')),
      ),
  ],
  note: switch (json.optional<String>('note')) {
    final note? when note.trim().isNotEmpty => note.trim(),
    _ => null,
  },
  total: Money.fromJson(json.field<Map<String, dynamic>>('total')),
  amountPaid: Money.fromJson(json.field<Map<String, dynamic>>('amount_paid')),
  balanceDue: Money.fromJson(json.field<Map<String, dynamic>>('balance_due')),
  // `true` here; the staff API gives the repeat as `{"id"}`.
  repeating: switch (json['repeating']) {
    null || false => false,
    _ => true,
  },
);

/// `GET promo-codes`: a code the gym gave this member (ADR 0061). Training
/// and class passes are covered when `all` or `chosen`.
MemberPromoCode memberPromoCodeFromJson(Map<String, dynamic> json) => MemberPromoCode(
  id: '${json.field<Object>('id')}',
  code: json.field<String>('code'),
  discount: json.field<String>('discount'),
  endsOn: switch (json.optional<String>('ends_on')) {
    final date? => LocalDate.parse(date),
    null => null,
  },
  coversPlans: json.optional<bool>('covers_plans') ?? true,
  coversTraining: (json.optional<String>('training_cover') ?? 'none') != 'none',
  coversClassPasses: (json.optional<String>('class_passes_cover') ?? 'none') != 'none',
);
