import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/desk_invoices_repository.dart';
import '../domain/desk_invoice.dart';
import 'invoice_sheet.dart';
import 'invoice_tile.dart';

/// The gym's invoices at the branches the staff member works at, newest
/// first. It opens on the overdue ones, which are the ones to call about.
class InvoicesPage extends ConsumerStatefulWidget {
  const InvoicesPage({super.key});

  @override
  ConsumerState<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends ConsumerState<InvoicesPage> {
  var _filter = InvoiceFilter.overdue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = deskInvoicesProvider((memberId: null, filter: _filter));
    final invoices = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    return Scaffold(
      appBar: PageBar(title: l10n.invoicesTitle),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            SegmentBar<InvoiceFilter>(
              name: 'invoices',
              options: [
                for (final filter in InvoiceFilter.values)
                  (
                    filter,
                    switch (filter) {
                      InvoiceFilter.overdue => l10n.invoiceOverdue,
                      InvoiceFilter.open => l10n.invoiceStatusOpen,
                      InvoiceFilter.partPaid => l10n.invoiceStatusPartPaid,
                      InvoiceFilter.paid => l10n.invoiceStatusPaid,
                      InvoiceFilter.all => l10n.cashAll,
                    },
                  ),
              ],
              selected: _filter,
              onSelected: (filter) => setState(() => _filter = filter),
            ),
            const SizedBox(height: 6),
            if (invoices.items.isEmpty && !invoices.isLoading && invoices.failure == null)
              EmptyNote(l10n.deskInvoicesNoneHere),
            for (final invoice in invoices.items)
              DeskInvoiceTile(
                key: Key('invoice-${invoice.id}'),
                invoice: invoice,
                showMember: true,
                onTap: () => showDeskInvoiceSheet(context, invoice, onChanged: notifier.refresh),
              ),
            ...pagedFooter(context, invoices, notifier.loadMore, notifier.refresh),
          ],
        ),
      ),
    );
  }
}
