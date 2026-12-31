import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/paper.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/payment_methods.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../data/billing_repository.dart';
import '../domain/billing.dart';
import 'pay_button.dart';
import 'payments_page.dart';

/// One invoice: what it covers, its status, and the receipt once paid.
class InvoicePage extends ConsumerWidget {
  const InvoicePage({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final invoice = ref.watch(invoiceProvider(invoiceId));

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(invoiceProvider(invoiceId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(
                onBack: () => context.pop(),
                title: invoice.value?.status == InvoiceStatus.open ? l10n.paymentDue : l10n.receiptTitle,
              ),
              const SizedBox(height: 18),
              switch (invoice) {
                AsyncData(:final value) => _InvoiceDetails(invoice: value),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(invoiceProvider(invoiceId)),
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

class _InvoiceDetails extends ConsumerWidget {
  const _InvoiceDetails({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final receipt = invoice.receipt;
    final about = receiptDescription(l10n, invoice);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Paper(
          status: InvoiceStatusText(status: invoice.status, icon: true),
          amount: invoice.total.number(languageCode),
          unit: invoice.total.unit(languageCode),
          about: about,
          rows: [
            DetailRow(label: l10n.receiptTitle, value: receipt?.number ?? invoice.number, line: false),
            if (receipt == null)
              DetailRow(label: l10n.issuedOn, value: dates.date(invoice.issuedOn))
            else
              DetailRow(
                label: l10n.paidOn,
                value: '${dates.date(LocalDate.of(receipt.paidAt.toLocal()))}\n${dates.time(receipt.paidAt)}',
              ),
            if (invoice.dueOn case final dueOn? when invoice.status == InvoiceStatus.open)
              DetailRow(label: l10n.dueDate, value: dates.date(dueOn)),
            if (receipt?.method case final method?)
              DetailRow(label: l10n.paymentMethod, value: paymentMethodName(l10n, method)),
            if (receipt?.reference case final reference?) DetailRow(label: l10n.paymentReference, value: reference),
            // One line for all of it says nothing the top doesn't.
            if (invoice.lines.length > 1 || invoice.lines.any((line) => line.description != about))
              for (final line in invoice.lines)
                DetailRow(
                  label: invoice.moved == null ? line.description : about,
                  value: line.amount.format(languageCode),
                ),
            DetailRow(label: l10n.total, value: invoice.total.format(languageCode), strong: true),
          ],
        ),
        if (receipt?.url case final url?) ...[
          const SizedBox(height: 24),
          PrimaryButton(
            label: l10n.openReceipt,
            icon: VoltIcons.openOutside,
            tone: ButtonTone.second,
            onPressed: () => unawaited(launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)),
          ),
        ],
        if (invoice.status == InvoiceStatus.open) ...[
          const SizedBox(height: 24),
          PayButton(label: l10n.payAmount(invoice.total.format(languageCode)), invoiceId: invoice.id),
        ],
      ],
    );
  }
}
