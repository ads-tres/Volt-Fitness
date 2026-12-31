import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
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
    this.outlined = false,
  })
    : assert(
        (invoiceId == null ? 0 : 1) + (memberInvoiceId == null ? 0 : 1) + (planId == null ? 0 : 1) + (start == null ? 0 : 1) ==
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

  /// A small brand-coloured button for cards, instead of the full-width one.
  final bool compact;

  /// The second choice beside another button.
  final bool outlined;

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
        null => await ref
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
      if (widget.compact || widget.outlined) return const SizedBox.shrink();
      return Text(
        context.l10n.payAtDesk,
        key: const Key('pay-at-desk'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleSmall,
      );
    }
    if (widget.outlined) {
      return OutlinedButton(
        onPressed: _starting ? null : _pay,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
        ),
        child: _starting
            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(widget.label, textAlign: TextAlign.center),
      );
    }
    if (!widget.compact) return PrimaryButton(label: widget.label, isLoading: _starting, onPressed: _pay);
    final brand = context.brand;
    return FilledButton(
      onPressed: _starting ? () {} : _pay,
      style: FilledButton.styleFrom(
        backgroundColor: brand.primary,
        foregroundColor: brand.onPrimary,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: _starting
          ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: brand.onPrimary))
          : Text(widget.label),
    );
  }
}
