import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';
import '../domain/billing.dart';
import 'billing_json.dart';

/// Billing at the selected gym, as the members-app contract has it: plans to
/// buy, receipts, and payment links that open Chapa's checkout. Every call
/// throws a [Failure] when it fails.
final class BillingRepository {
  BillingRepository(this._api, this._gym);

  final ApiClient _api;

  /// The selected gym's slug.
  final String? Function() _gym;

  String _path(String path) => gymPath(_gym(), path);

  /// The plans the member can buy at their home branch, cheapest first,
  /// each with what this member pays. With [promoCode], also with the code;
  /// a code that can't be used is a [ValidationFailure] on `promo_code`.
  Future<List<Plan>> plans({String? promoCode}) async {
    final response = await _api.get(_path('/plans'), query: {'promo_code': ?promoCode});
    return readResponse(() => [for (final plan in (response! as Map<String, dynamic>).objects('data')) planFromJson(plan)]);
  }

  /// The codes the gym gave this member alone that they can still use,
  /// soonest ending first.
  Future<List<MemberPromoCode>> memberPromoCodes() async {
    final response = await _api.get(_path('/promo-codes'));
    return readResponse(
      () => [for (final code in (response! as Map<String, dynamic>).objects('data')) memberPromoCodeFromJson(code)],
    );
  }

  /// The latest receipts, newest first.
  Future<List<Invoice>> invoices() async {
    final response = await _api.get(_path('/payments'));
    return readResponse(
      () => [for (final receipt in (response! as Map<String, dynamic>).objects('data')) invoiceFromJson(receipt)],
    );
  }

  Future<Invoice> invoice(String id) async {
    final data = dataObject(await _api.get(_path('/payments/$id')));
    return readResponse(() => invoiceFromJson(data));
  }

  /// The invoices the gym raised to the member, newest first (ADR 0071).
  Future<List<MemberInvoice>> memberInvoices() async {
    final response = await _api.get(_path('/invoices'));
    return readResponse(
      () => [for (final invoice in (response! as Map<String, dynamic>).objects('data')) memberInvoiceFromJson(invoice)],
    );
  }

  /// One of the member's invoices; another member's is a [NotFoundFailure].
  Future<MemberInvoice> memberInvoice(String id) async {
    final data = dataObject(await _api.get(_path('/invoices/$id')));
    return readResponse(() => memberInvoiceFromJson(data));
  }

  /// Starts paying what is owed on a membership ([invoiceId] is the
  /// membership, see [OutstandingInvoice]) or on an invoice the gym raised
  /// ([memberInvoiceId]), or buying a plan. The API works out the amount and
  /// asks Chapa for a checkout page. Asking again gives the same open link,
  /// so a retry never charges twice.
  ///
  /// A plan bought with [promoCode] is charged the code's price. What a
  /// membership owes can be paid in parts, [pay] saying how much; the
  /// member's own unpaid link for another amount is replaced.
  Future<PaymentAttempt> startPayment({
    String? invoiceId,
    String? memberInvoiceId,
    String? planId,
    String? promoCode,
    PayWhat? pay,
  }) async {
    assert(
      [invoiceId, memberInvoiceId, planId].nonNulls.length == 1,
      'Pay a membership, an invoice or a plan: one of them',
    );
    final path = switch ((invoiceId, memberInvoiceId, planId)) {
      (final membership?, _, _) => '/memberships/$membership/payment-link',
      (_, final invoice?, _) => '/invoices/$invoice/payment-link',
      (_, _, final plan) => '/plans/$plan/purchase',
    };
    final data = dataObject(
      await _api.post(
        _path(path),
        body: switch ((planId, promoCode, pay)) {
          (_?, final code?, _) => {'promo_code': code},
          (null, _, final pay?) => {'pay': pay.api},
          _ => null,
        },
      ),
    );
    return readResponse(() => paymentAttemptFromJson(data));
  }

  /// The payment link as the API last heard of it.
  Future<PaymentAttempt> attempt(String id) async {
    final data = dataObject(await _api.get(_path('/payment-links/$id')));
    return readResponse(() => paymentAttemptFromJson(data));
  }

  /// Has the API ask Chapa about the payment now, after the member comes
  /// back from the checkout. The API allows ten a minute.
  Future<PaymentAttempt> check(String id) async {
    final data = dataObject(await _api.post(_path('/payment-links/$id/check')));
    return readResponse(() => paymentAttemptFromJson(data));
  }
}

final billingRepositoryProvider = Provider<BillingRepository>(
  (ref) => BillingRepository(ref.watch(apiClientProvider), () => ref.read(selectedOrganizationProvider)?.id),
);

/// The promo code the member applied at the selected gym: kept while the
/// app runs, forgotten when the gym changes, never stored on the phone.
final class PromoCodeController extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
    return null;
  }

  /// Checks [code] with the API and applies it. Throws the API's
  /// [ValidationFailure] when it can't be used; the code stays as it was.
  Future<void> apply(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) return;
    await ref.read(billingRepositoryProvider).plans(promoCode: trimmed);
    state = trimmed;
  }

  void remove() => state = null;
}

final promoCodeProvider = NotifierProvider<PromoCodeController, String?>(PromoCodeController.new);

final memberPromoCodesProvider = FutureProvider.autoDispose<List<MemberPromoCode>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(billingRepositoryProvider).memberPromoCodes();
});

final plansProvider = FutureProvider.autoDispose<List<Plan>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(billingRepositoryProvider).plans(promoCode: ref.watch(promoCodeProvider));
});

final invoicesProvider = FutureProvider.autoDispose<List<Invoice>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(billingRepositoryProvider).invoices();
});

/// The invoices the gym raised to the member at the selected gym.
final memberInvoicesProvider = FutureProvider.autoDispose<List<MemberInvoice>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(billingRepositoryProvider).memberInvoices();
});

final memberInvoiceProvider = FutureProvider.autoDispose.family<MemberInvoice, String>(
  (ref, id) => ref.watch(billingRepositoryProvider).memberInvoice(id),
);

final invoiceProvider = FutureProvider.autoDispose.family<Invoice, String>(
  (ref, id) => ref.watch(billingRepositoryProvider).invoice(id),
);
