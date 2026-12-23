import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      title: Text('${invoice.number} · ${deskInvoiceStatusLabel(l10n, invoice)}'),
      titleTextStyle: textTheme.bodyLarge?.copyWith(color: invoice.overdue ? AppColors.danger : null),
      subtitle: Text(
        [
          if (showMember) invoice.memberName,
          invoice.lines.map((line) => line.description).join(', '),
          if (invoice.dueOn case final day? when owing) l10n.dueOn(dates.date(day)) else dates.date(invoice.issuedOn),
        ].join('\n'),
      ),
      trailing: Text(
        (owing ? invoice.balanceDue : invoice.total).format(languageCode),
        style: textTheme.titleSmall?.copyWith(
          decoration: invoice.status == DeskInvoiceStatus.cancelled ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}
