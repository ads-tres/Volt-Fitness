import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/paper.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/date_text.dart';
import '../data/billing_repository.dart';
import '../domain/billing.dart';
import 'pay_button.dart';
import 'payments_page.dart';

/// One invoice the gym raised (ADR 0071): its lines, what is paid and still
/// owed, and the way to pay the rest.
class MemberInvoicePage extends ConsumerWidget {
  const MemberInvoicePage({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final invoice = ref.watch(memberInvoiceProvider(invoiceId));

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(memberInvoiceProvider(invoiceId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(
                // Opened from a notification there may be nothing to go back to.
                onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.payments),
                title: l10n.invoiceWord,
              ),
              const SizedBox(height: 18),
              switch (invoice) {
                AsyncData(:final value) => _Details(invoice: value),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(memberInvoiceProvider(invoiceId)),
                ),
                _ => const LoadingNote(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.invoice});

  final MemberInvoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final shown = invoice.canPay ? invoice.balanceDue : invoice.total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Paper(
          status: MemberInvoiceStatusText(invoice: invoice),
          amount: shown.number(languageCode),
          unit: shown.unit(languageCode),
          about: [invoice.title, if (invoice.repeating) l10n.invoiceRepeating].join('\n'),
          rows: [
            DetailRow(label: l10n.invoiceWord, value: invoice.number, line: false),
            if (invoice.dueOn case final dueOn?)
              DetailRow(
                label: l10n.dueDate,
                value: dates.date(dueOn),
                valueColor: invoice.overdue && invoice.canPay ? AppColors.attention : null,
              ),
            DetailRow(label: l10n.issuedOn, value: dates.date(invoice.issuedOn)),
            if (invoice.branchName case final branch?) DetailRow(label: l10n.invoiceBranch, value: branch),
            // One line for all of it says nothing the top doesn't.
            if (invoice.lines.length > 1 ||
                invoice.lines.any((line) => line.quantity > 1 || line.description != invoice.title))
              for (final line in invoice.lines)
                DetailRow(
                  label: line.description,
                  note: line.quantity > 1
                      ? l10n.invoiceLineQuantity(line.quantity, line.unitPrice.format(languageCode))
                      : null,
                  value: line.amount.format(languageCode),
                ),
            DetailRow(label: l10n.total, value: invoice.total.format(languageCode), strong: true),
            if (invoice.amountPaid.amountMinor > 0) ...[
              DetailRow(label: l10n.invoicePaidSoFar, value: invoice.amountPaid.format(languageCode)),
              if (invoice.canPay)
                DetailRow(label: l10n.invoiceBalanceDue, value: invoice.balanceDue.format(languageCode), strong: true),
            ],
          ],
          below: switch (invoice.note) {
            final note? => LineRow(
              lineAbove: true,
              line: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.invoiceNote, style: textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(note, style: textTheme.bodyMedium),
                ],
              ),
            ),
            null => null,
          },
        ),
        if (invoice.canPay) ...[
          const SizedBox(height: 24),
          PayButton(label: l10n.payAmount(invoice.balanceDue.format(languageCode)), memberInvoiceId: invoice.id),
          if (ref.watch(gymShowsProvider(GymFeature.onlinePayments))) ...[
            const SizedBox(height: 14),
            Text(l10n.invoicePayHint, textAlign: TextAlign.center, style: textTheme.bodySmall),
          ],
        ],
      ],
    );
  }
}

/// An invoice still owed on, at the top of the payments: what for, how
/// much, and paying it. Tapping it opens the invoice.
class MemberInvoiceDue extends ConsumerWidget {
  const MemberInvoiceDue({super.key, required this.invoice});

  final MemberInvoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final late = invoice.overdue;
    return DueRow(
      about: switch (invoice.dueOn) {
        _ when late => l10n.whatOverdue(invoice.title),
        final dueOn? => l10n.whatDueOn(invoice.title, ref.watch(dateTextProvider).dayMonth(dueOn)),
        null => invoice.title,
      },
      amount: invoice.balanceDue,
      late: late,
      button: PayButton(label: l10n.pay, memberInvoiceId: invoice.id, compact: true),
      onTap: () => context.go(AppRoutes.invoice(invoice.id)),
    );
  }
}

/// An invoice in a list, once settled.
class MemberInvoiceRow extends ConsumerWidget {
  const MemberInvoiceRow({super.key, required this.invoice});

  final MemberInvoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PaidRow(
    title: invoice.title,
    subtitle: '${ref.watch(dateTextProvider).date(invoice.issuedOn)} · ${invoice.number}',
    amount: invoice.total,
    status: MemberInvoiceStatusText(invoice: invoice),
    onTap: () => context.go(AppRoutes.invoice(invoice.id)),
  );
}

/// Unpaid, part paid, overdue, paid or cancelled.
class MemberInvoiceStatusText extends StatelessWidget {
  const MemberInvoiceStatusText({super.key, required this.invoice});

  final MemberInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const end = TextAlign.end;
    return switch (invoice.status) {
      _ when invoice.overdue && invoice.canPay => StatusText.attention(l10n.invoiceOverdue, textAlign: end),
      MemberInvoiceStatus.open => StatusText.attention(l10n.invoiceStatusOpen, textAlign: end),
      MemberInvoiceStatus.partPaid => StatusText.attention(l10n.invoiceStatusPartPaid, textAlign: end),
      MemberInvoiceStatus.paid => StatusText.success(l10n.invoiceStatusPaid, textAlign: end),
      MemberInvoiceStatus.cancelled => StatusText(l10n.invoiceStatusVoid, textAlign: end),
      MemberInvoiceStatus.unknown => StatusText(l10n.statusUnknown, textAlign: end),
    };
  }
}
