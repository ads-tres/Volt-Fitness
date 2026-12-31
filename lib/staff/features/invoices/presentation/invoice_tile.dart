import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../domain/desk_invoice.dart';

/// "Overdue", or else where the invoice stands with its money.
String deskInvoiceStatusLabel(AppLocalizations l10n, DeskInvoice invoice) => invoice.overdue
    ? l10n.invoiceOverdue
    : switch (invoice.status) {
        DeskInvoiceStatus.open => l10n.invoiceStatusOpen,
        DeskInvoiceStatus.partPaid => l10n.invoiceStatusPartPaid,
        DeskInvoiceStatus.paid => l10n.invoiceStatusPaid,
        DeskInvoiceStatus.cancelled => l10n.invoiceStatusVoid,
        DeskInvoiceStatus.unknown => '',
      };

/// An invoice in a list: its number and status, what it is for, and what is
/// owed on it, or else its total. [showMember] when the list is everyone's.
class DeskInvoiceTile extends ConsumerWidget {
  const DeskInvoiceTile({super.key, required this.invoice, required this.onTap, this.showMember = false});

  final DeskInvoice invoice;
  final VoidCallback onTap;
  final bool showMember;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final owing = invoice.status.isOwing;
    final what = invoice.lines.map((line) => line.description).join(', ');
    final day = switch (invoice.dueOn) {
      final day? when owing => l10n.dueOn(dates.date(day)),
      _ => dates.date(invoice.issuedOn),
    };
    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 13),
      onTap: onTap,
      child: Row(
        children: [
          if (showMember) ...[Initials(name: invoice.memberName), const SizedBox(width: 14)],
          Expanded(
            child: EndRow(
              start: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(showMember ? invoice.memberName : what, style: textTheme.titleSmall),
                  Text([if (showMember) what, invoice.number, day].join(' · '), style: textTheme.bodySmall),
                ],
              ),
              end: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    (owing ? invoice.balanceDue : invoice.total).format(languageCode),
                    textAlign: TextAlign.end,
                    style: textTheme.titleSmall?.copyWith(
                      decoration: invoice.status == DeskInvoiceStatus.cancelled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  StatusText(
                    deskInvoiceStatusLabel(l10n, invoice),
                    textAlign: TextAlign.end,
                    color: invoice.overdue
                        ? AppColors.attention
                        : invoice.status == DeskInvoiceStatus.paid
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
