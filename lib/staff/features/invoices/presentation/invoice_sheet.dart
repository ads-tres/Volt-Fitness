import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_invoices_repository.dart';
import '../domain/desk_invoice.dart';
import 'invoice_tile.dart';

enum _Next { pay, cancelled }

/// One invoice in full. What is owed on it can be paid here, and owners and
/// managers cancel one nothing is paid on. [onChanged] runs after either.
Future<void> showDeskInvoiceSheet(BuildContext context, DeskInvoice invoice, {required VoidCallback onChanged}) async {
  final l10n = context.l10n;
  final next = await showModalBottomSheet<_Next>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => _InvoiceSheet(invoice: invoice),
  );
  if (next == null) return;
  if (next == _Next.cancelled) onChanged();
  if (!context.mounted) return;
  switch (next) {
    case _Next.pay:
      await showTakePaymentSheet(
        context,
        (id: invoice.memberId, name: invoice.memberName, phone: invoice.memberPhone),
        payFor: (DueKind.invoice, invoice.id),
        onPaid: onChanged,
      );
    case _Next.cancelled:
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.deskInvoiceCancelled)));
  }
}

class _InvoiceSheet extends ConsumerWidget {
  const _InvoiceSheet({required this.invoice});

  final DeskInvoice invoice;

  Future<void> _cancel(BuildContext context) async {
    final navigator = Navigator.of(context);
    final cancelled = await showDialog<bool>(
      context: context,
      builder: (context) => _CancelInvoiceDialog(invoice: invoice),
    );
    if (cancelled ?? false) navigator.pop(_Next.cancelled);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final roles = ref.watch(deskRolesProvider);
    final faint = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);

    Widget row(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style ?? faint)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: style ?? textTheme.bodyMedium),
          ),
        ],
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.invoiceTitle(invoice.number), style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${invoice.memberName} · ${deskInvoiceStatusLabel(l10n, invoice)}',
              style: textTheme.titleSmall?.copyWith(color: invoice.overdue ? AppColors.danger : null),
            ),
            const Divider(height: 28, color: AppColors.line),
            for (final line in invoice.lines)
              row(
                line.quantity == 1
                    ? line.description
                    : '${line.description}\n'
                          '${l10n.invoiceLineQuantity(line.quantity, line.unitPrice.format(languageCode))}',
                line.amount.format(languageCode),
                style: textTheme.bodyMedium,
              ),
            const Divider(height: 28, color: AppColors.line),
            row(l10n.total, invoice.total.format(languageCode), style: textTheme.titleSmall),
            if (invoice.amountPaid.amountMinor > 0) row(l10n.invoicePaidSoFar, invoice.amountPaid.format(languageCode)),
            if (invoice.status.isOwing && invoice.amountPaid.amountMinor > 0)
              row(l10n.invoiceBalanceDue, invoice.balanceDue.format(languageCode), style: textTheme.titleSmall),
            const SizedBox(height: 12),
            row(l10n.dueDate, switch (invoice.dueOn) {
              final day? => dates.date(day),
              null => l10n.deskInvoiceNoDueDate,
            }),
            row(l10n.issuedOn, [dates.date(invoice.issuedOn), ?invoice.issuedBy].join(' · ')),
            if (invoice.branchName case final branch?) row(l10n.invoiceBranch, branch),
            if (invoice.note case final note?) row(l10n.invoiceNote, note),
            if (invoice.repeats) Text(l10n.invoiceRepeating, style: faint),
            if (invoice.cancelReason case final reason?) row(l10n.deskCancelReason, reason),
            if (invoice.status.isOwing) ...[
              const SizedBox(height: 20),
              PrimaryButton(label: l10n.deskTakePayment, onPressed: () => Navigator.of(context).pop(_Next.pay)),
            ],
            if (roles.mayCancel && invoice.status == DeskInvoiceStatus.open) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('cancel-invoice'),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () => _cancel(context),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: Text(l10n.deskCancelInvoice),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks why, and cancels; the API's refusal shows in the dialog.
class _CancelInvoiceDialog extends ConsumerStatefulWidget {
  const _CancelInvoiceDialog({required this.invoice});

  final DeskInvoice invoice;

  @override
  ConsumerState<_CancelInvoiceDialog> createState() => _CancelInvoiceDialogState();
}

class _CancelInvoiceDialogState extends ConsumerState<_CancelInvoiceDialog> {
  final _reason = TextEditingController();
  var _cancelling = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _cancelling = true;
      _error = null;
    });
    try {
      await ref.read(deskInvoicesRepositoryProvider).cancel(widget.invoice.id, reason: _reason.text);
      navigator.pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _cancelling = false;
        _error = switch (failure) {
          ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty => fieldErrors.values.first.first,
          _ => failureMessage(l10n, failure),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
      title: Text(l10n.deskCancelInvoiceTitle(widget.invoice.number)),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.deskCancelInvoiceBody),
          const SizedBox(height: 16),
          TextField(
            key: const Key('cancel-invoice-reason'),
            controller: _reason,
            enabled: !_cancelling,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.deskCancelReason,
              counterText: '',
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _cancelling ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.deskKeepMembership),
        ),
        FilledButton(
          key: const Key('confirm-cancel-invoice'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: _cancelling ? null : _cancel,
          child: Text(l10n.deskCancelInvoice),
        ),
      ],
    );
  }
}
