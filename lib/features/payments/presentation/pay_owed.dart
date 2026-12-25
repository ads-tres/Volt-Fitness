import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/agreed_parts_list.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../domain/billing.dart';
import 'pay_button.dart';

/// What is owed on a membership, training or a class pass, and the way to
/// pay it. Agreed in parts (the API's ADR 0077), it shows them, and offers
/// what is due now or all of it.
class PayOwed extends ConsumerWidget {
  const PayOwed({super.key, required this.owed, required this.parts, this.details, this.membershipId, this.start})
    : assert((membershipId == null) != (start == null), 'Pay a membership, or something else');

  /// Everything still owed.
  final Money owed;
  final AgreedParts? parts;

  /// Under the amount, such as what it is for.
  final String? details;

  /// The membership to pay towards.
  final String? membershipId;

  /// Starts paying for anything else.
  final Future<PaymentAttempt> Function(WidgetRef ref, PayWhat? pay)? start;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final parts = this.parts;
    // On the last part, what is due now is all of it.
    final inParts = parts != null && parts.dueNow.amountMinor < owed.amountMinor;
    final now = parts?.dueNow ?? owed;
    final details = [?this.details, if (inParts) l10n.partsInAll(owed.format(languageCode))].join(' · ');

    PayButton button(String label, PayWhat? pay, {bool outlined = false}) => PayButton(
      key: Key('pay-${pay?.name ?? 'owed'}'),
      label: label,
      invoiceId: membershipId,
      pay: pay,
      start: switch (start) {
        final start? => (ref) => start(ref, pay),
        null => null,
      },
      outlined: outlined,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          parts == null ? l10n.amountDue : l10n.partsDueNow,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(now.format(languageCode), style: textTheme.headlineMedium?.copyWith(fontSize: 30, letterSpacing: -0.6)),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(details, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
        ],
        if (parts != null) ...[const Divider(height: 28, color: AppColors.line), AgreedPartsList(agreed: parts)],
        const SizedBox(height: 16),
        if (inParts) ...[
          button(l10n.payDueNow(now.format(languageCode)), PayWhat.dueNow),
          const SizedBox(height: 10),
          button(l10n.payAllOfIt(owed.format(languageCode)), PayWhat.all, outlined: true),
        ] else
          // A link for less may be open from before the last part.
          button(l10n.payNow, parts == null ? null : PayWhat.all),
      ],
    );
  }
}
