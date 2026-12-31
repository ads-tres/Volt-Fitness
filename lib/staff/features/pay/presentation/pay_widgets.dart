import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../scan/presentation/check_in_result.dart';
import '../domain/staff_pay.dart';
import 'pay_text.dart';

/// A line with something on the left and its amount on the right, with what
/// it comes from under it.
class PayRow extends StatelessWidget {
  const PayRow({super.key, required this.label, required this.amount, this.under = const [], this.isTotal = false});

  final String label;
  final String amount;
  final List<String> under;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = isTotal ? textTheme.titleMedium : textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: style),
                for (final line in under)
                  Text(line, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(amount, textAlign: TextAlign.end, style: isTotal ? style : textTheme.titleSmall),
        ],
      ),
    );
  }
}

/// What makes up someone's pay, as on a payslip: what they earned, what is
/// taken off, and what is left.
class PayLines extends ConsumerWidget {
  const PayLines({super.key, required this.lines, required this.sums, required this.netLabel, required this.gymAdds});

  final List<PayLine> lines;
  final PaySums sums;

  /// "Paid" or "To pay".
  final String netLabel;

  /// Says what the gym adds to their pension.
  final String Function(String amount) gymAdds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final pension = lines.where((line) => line.kind == 'pension').firstOrNull;
    final gymPension = pension?.details.number('gym_minor') ?? 0;

    Widget row(PayLine line) => PayRow(
      key: Key('line-${line.kind}'),
      label: payLineName(l10n, line),
      amount: line.amount.format(languageCode),
      under: [
        ?payLineFrom(l10n, line.kind, line.details, currency: line.amount.currency, languageCode: languageCode),
        ?payLineNote(line),
      ],
    );

    List<Widget> side(String title, Iterable<PayLine> lines) => [
      if (lines.isNotEmpty) ...[
        Text(title, style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary)),
        for (final line in lines) row(line),
        const Divider(height: 14, color: AppColors.line),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...side(l10n.staffPayEarned, lines.where((line) => line.amount.amountMinor >= 0)),
        ...side(l10n.staffPayDeductions, lines.where((line) => line.amount.amountMinor < 0)),
        PayRow(key: const Key('net'), label: netLabel, amount: sums.net.format(languageCode), isTotal: true),
        if (gymPension > 0 && pension != null)
          Text(
            gymAdds(Money(gymPension, pension.amount.currency).format(languageCode)),
            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

/// Where someone's pay stands, in its colour.
class PayStatusText extends StatelessWidget {
  const PayStatusText({super.key, required this.status});

  final PayStatus status;

  @override
  Widget build(BuildContext context) => switch (payStatusText(context.l10n, status)) {
    (final text, final color) => Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color)),
    null => const SizedBox.shrink(),
  };
}

/// Something to look at before the pay is approved.
class PayWarning extends StatelessWidget {
  const PayWarning({super.key, required this.text, this.color = offlineColor});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
        ),
      ],
    ),
  );
}

/// A bank account: its number, bank and the name it is in.
class PayAccountLines extends StatelessWidget {
  const PayAccountLines({super.key, required this.account});

  final PayAccount account;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(account.number, style: textTheme.titleMedium),
        Text('${account.bankName} · ${account.holderName}', style: textTheme.bodyMedium),
      ],
    );
  }
}
