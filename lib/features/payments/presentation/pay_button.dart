import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../data/billing_repository.dart';
import '../domain/billing.dart';

/// Pays what a membership or an invoice owes, or buys a plan: the API starts a Chapa payment and
/// the checkout opens. Shows why when it can't start. At a gym that takes no
/// payments in the app it says to pay at the front desk instead, or nothing
/// where it is small or the second choice.
class PayButton extends ConsumerStatefulWidget {
  const PayButton({
    super.key,
    required this.label,
    this.invoiceId,
    this.memberInvoiceId,
    this.planId,
    this.start,
    this.closesSheet = false,
    this.promoCode,
    this.pay,
    this.compact = false,
    this.tone = ButtonTone.main,
    this.isSecondChoice = false,
  }) : assert(
         (invoiceId == null ? 0 : 1) +
                 (memberInvoiceId == null ? 0 : 1) +
                 (planId == null ? 0 : 1) +
                 (start == null ? 0 : 1) ==
             1,
         'Pay a membership, an invoice, a plan or something else: one of them',
       );

  final String label;

  /// The membership whose balance it pays (an `OutstandingInvoice`).
  final String? invoiceId;

  /// An invoice the gym raised.
  final String? memberInvoiceId;

  /// Starts any other payment, such as buying training.
  final Future<PaymentAttempt> Function(WidgetRef ref)? start;

  /// Closes the sheet it is on as the checkout opens, so the sheet isn't
  /// left open behind the result.
  final bool closesSheet;
  final String? planId;

  /// Buys the plan with this code, charged at its price.
  final String? promoCode;

  /// How much of what a membership owes, when it is paid in parts.
  final PayWhat? pay;

  /// As wide as its label, beside an amount.
  final bool compact;
  final ButtonTone tone;

  /// Under another button to pay, so it needn't repeat how to pay.
  final bool isSecondChoice;

  @override
  ConsumerState<PayButton> createState() => _PayButtonState();
}

class _PayButtonState extends ConsumerState<PayButton> {
  var _starting = false;

  Future<void> _pay() async {
    setState(() => _starting = true);
    try {
      final attempt = switch (widget.start) {
        final start? => await start(ref),
        null =>
          await ref
              .read(billingRepositoryProvider)
              .startPayment(
                invoiceId: widget.invoiceId,
                memberInvoiceId: widget.memberInvoiceId,
                planId: widget.planId,
                promoCode: widget.promoCode,
                pay: widget.pay,
              ),
      };
      if (!mounted) return;
      final router = GoRouter.of(context);
      if (widget.closesSheet) Navigator.of(context).pop();
      unawaited(router.push(AppRoutes.checkout(attempt.id), extra: attempt));
    } on Failure catch (failure) {
      if (mounted) {
        // A refusal names its reason, such as a plan free at the desk.
        final message = switch (failure) {
          ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty => fieldErrors.values.first.first,
          ValidationFailure(message: final message?) => message,
          _ => failureMessage(context.l10n, failure),
        };
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(gymShowsProvider(GymFeature.onlinePayments))) {
      if (widget.compact || widget.isSecondChoice) return const SizedBox.shrink();
      return Text(
        context.l10n.payAtDesk,
        key: const Key('pay-at-desk'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleSmall,
      );
    }
    return PrimaryButton(
      label: widget.label,
      isLoading: _starting,
      tone: widget.tone,
      compact: widget.compact,
      onPressed: _pay,
    );
  }
}
