import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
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

/// One invoice the gym raised (ADR 0071): its lines, what is paid and still
/// owed, and the way to pay the rest.
class MemberInvoicePage extends ConsumerWidget {
  const MemberInvoicePage({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final invoice = ref.watch(memberInvoiceProvider(invoiceId));

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(memberInvoiceProvider(invoiceId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  // Opened from a notification there may be nothing to go back to.
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.payments),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: switch (invoice) {
                  AsyncData(:final value) => l10n.invoiceTitle(value.number),
                  _ => '',
                },
              ),
              const SizedBox(height: 24),
              switch (invoice) {
                AsyncData(:final value) => _Details(invoice: value),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(memberInvoiceProvider(invoiceId)),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                ),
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
    final dueOn = invoice.dueOn;
    final partPaid = invoice.amountPaid.amountMinor > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(invoice.title, style: textTheme.titleMedium)),
                  MemberInvoiceStatusText(invoice: invoice),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                (invoice.canPay ? invoice.balanceDue : invoice.total).format(languageCode),
                style: textTheme.headlineMedium?.copyWith(fontSize: 30, letterSpacing: -0.6),
              ),
              if (invoice.repeating) ...[
                const SizedBox(height: 4),
                Text(l10n.invoiceRepeating, style: textTheme.bodySmall),
              ],
              const Divider(height: 28, color: AppColors.line),
              _Row(label: l10n.issuedOn, value: dates.date(invoice.issuedOn)),
              if (dueOn != null) ...[
                const SizedBox(height: 10),
                _Row(
                  label: l10n.dueDate,
                  value: dates.date(dueOn),
                  color: invoice.overdue && invoice.canPay ? AppColors.danger : null,
                ),
              ],
              if (invoice.branchName case final branch?) ...[
                const SizedBox(height: 10),
                _Row(label: l10n.invoiceBranch, value: branch),
              ],
              const Divider(height: 28, color: AppColors.line),
              for (final line in invoice.lines) ...[
                _Line(line: line),
                const SizedBox(height: 10),
              ],
              _Row(label: l10n.total, value: invoice.total.format(languageCode), strong: true),
              if (partPaid) ...[
                const SizedBox(height: 10),
                _Row(label: l10n.invoicePaidSoFar, value: invoice.amountPaid.format(languageCode)),
                if (invoice.canPay) ...[
                  const SizedBox(height: 10),
                  _Row(label: l10n.invoiceBalanceDue, value: invoice.balanceDue.format(languageCode), strong: true),
                ],
              ],
              if (invoice.note case final note?) ...[
                const Divider(height: 28, color: AppColors.line),
                Text(l10n.invoiceNote, style: textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(note, style: textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        if (invoice.canPay) ...[
          const SizedBox(height: 24),
          PayButton(
            label: l10n.payAmount(invoice.balanceDue.format(languageCode)),
            memberInvoiceId: invoice.id,
          ),
          if (ref.watch(gymShowsProvider(GymFeature.onlinePayments))) ...[
            const SizedBox(height: 12),
            Text(
              l10n.invoicePayHint,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ],
    );
  }
}

/// A line: its description, and how many at what price when more than one.
class _Line extends ConsumerWidget {
  const _Line({required this.line});

  final MemberInvoiceLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languageCode = ref.watch(languageCodeProvider);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(line.description, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              if (line.quantity > 1)
                Text(
                  context.l10n.invoiceLineQuantity(line.quantity, line.unitPrice.format(languageCode)),
                  style: textTheme.bodySmall,
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Text(line.amount.format(languageCode), textAlign: TextAlign.end, style: textTheme.titleSmall),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.strong = false, this.color});

  final String label;
  final String value;
  final bool strong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: strong ? textTheme.titleSmall : textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 3,
          child: Text(value, textAlign: TextAlign.end, style: textTheme.titleSmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// An invoice in a list: what it is for, its number and due date, and what
/// is still owed on it, or its total once settled.
class MemberInvoiceRow extends ConsumerWidget {
  const MemberInvoiceRow({super.key, required this.invoice});

  final MemberInvoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final dueOn = invoice.dueOn;
    final owing = invoice.canPay;
    final details = [
      invoice.number,
      if (owing && dueOn != null) l10n.dueOn(dates.dayMonth(dueOn)),
    ].join(' · ');
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go(AppRoutes.invoice(invoice.id)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: owing ? AppColors.danger.withValues(alpha: 0.1) : const Color(0xFFF2EEE8),
              borderRadius: BorderRadius.circular(AppRadii.tile),
            ),
            child: Icon(Icons.request_quote_rounded, color: owing ? AppColors.danger : AppColors.ink, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice.title, style: textTheme.titleSmall),
                Text(details, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // May wrap, as "overdue" is long in Amharic at large text.
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  (owing ? invoice.balanceDue : invoice.total).format(ref.watch(languageCodeProvider)),
                  textAlign: TextAlign.end,
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                MemberInvoiceStatusText(invoice: invoice),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Unpaid, part paid, overdue, paid or cancelled.
class MemberInvoiceStatusText extends StatelessWidget {
  const MemberInvoiceStatusText({super.key, required this.invoice});

  final MemberInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, color) = switch (invoice.status) {
      _ when invoice.overdue && invoice.canPay => (l10n.invoiceOverdue, AppColors.danger),
      MemberInvoiceStatus.open => (l10n.invoiceStatusOpen, AppColors.danger),
      MemberInvoiceStatus.partPaid => (l10n.invoiceStatusPartPaid, AppColors.danger),
      MemberInvoiceStatus.paid => (l10n.invoiceStatusPaid, context.brand.primary),
      MemberInvoiceStatus.cancelled => (l10n.invoiceStatusVoid, AppColors.textTertiary),
      MemberInvoiceStatus.unknown => (l10n.statusUnknown, AppColors.textTertiary),
    };
    return Text(
      label,
      textAlign: TextAlign.end,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
    );
  }
}
