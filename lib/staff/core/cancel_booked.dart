import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/widgets/surfaces.dart';
import '../../core/localization/l10n.dart';
import '../../core/money/money.dart';
import '../../l10n/app_localizations.dart';

/// Asks whether to cancel what a member booked. With [fee], it is too late
/// to be free for them (the gym platform's ADR 0087), and the desk says
/// whether they pay it: yes, unless switched off. Answers null to keep it,
/// and otherwise whether to charge.
Future<bool?> askToCancelForMember(
  BuildContext context, {
  required String title,
  required String body,
  required String keepLabel,
  required String confirmLabel,
  required Key confirmKey,
  bool isDanger = false,
  Money? fee,
}) => showDialog<bool>(
  context: context,
  builder: (context) => _CancelDialog(
    title: title,
    body: body,
    keepLabel: keepLabel,
    confirmLabel: confirmLabel,
    confirmKey: confirmKey,
    isDanger: isDanger,
    fee: fee,
  ),
);

/// What came of the [fee], to add to what is said once it is cancelled.
String lateFeeSaid(AppLocalizations l10n, Money fee, {required bool charged}) {
  final amount = fee.format(l10n.localeName);
  return charged ? l10n.deskLateFeeCharged(amount) : l10n.deskLateFeeLeftOff(amount);
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog({
    required this.title,
    required this.body,
    required this.keepLabel,
    required this.confirmLabel,
    required this.confirmKey,
    required this.isDanger,
    required this.fee,
  });

  final String title;
  final String body;
  final String keepLabel;
  final String confirmLabel;
  final Key confirmKey;
  final bool isDanger;
  final Money? fee;

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  late var _charge = widget.fee != null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.body),
          if (widget.fee case final fee?) ...[
            const SizedBox(height: 12),
            TileLine(
              child: SwitchListTile(
                key: const Key('charge-fee'),
                contentPadding: EdgeInsets.zero,
                value: _charge,
                onChanged: (charge) => setState(() => _charge = charge),
                title: Text(l10n.deskChargeLateFee(fee.format(l10n.localeName))),
              ),
            ),
            Text(
              l10n.deskChargeLateFeeHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(widget.keepLabel)),
        FilledButton(
          key: widget.confirmKey,
          style: widget.isDanger ? FilledButton.styleFrom(backgroundColor: AppColors.attention) : null,
          onPressed: () => Navigator.of(context).pop(_charge),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
