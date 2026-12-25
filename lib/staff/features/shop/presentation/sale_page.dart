import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/desk_shop_repository.dart';
import '../domain/desk_shop.dart';

/// One sale at the desk shop, with what was sold and how it was paid.
/// Owners and managers void one sold by mistake or brought back.
class SalePage extends ConsumerWidget {
  const SalePage({super.key, required this.saleId});

  final int saleId;

  Future<void> _void(BuildContext context, WidgetRef ref, ShopSale sale) async {
    final l10n = context.l10n;
    final voided = await askToCancel(
      context,
      name: 'void-sale',
      title: l10n.shopVoidTitle(sale.number),
      body: sale.invoiceNumber == null ? l10n.shopVoidPaidBody : l10n.shopVoidLaterBody,
      confirmLabel: l10n.shopVoid,
      reasonLabel: l10n.cashVoidReason,
      cancel: (reason) => ref.read(deskShopRepositoryProvider).voidSale(sale.id, reason: reason),
    );
    if (!voided || !context.mounted) return;
    reloadShop(ref.invalidate);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.shopVoidDone)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = shopSaleProvider(saleId);
    final loaded = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (loaded.value) {
          final sale? => l10n.shopSaleTitle(sale.number),
          null => l10n.shopTitle,
        }),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (loaded) {
            AsyncData(:final value) => _content(context, ref, value),
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(provider),
              ),
            ],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, ShopSale sale) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    String format(Money money) => money.format(languageCode);

    Widget row(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: style ?? textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: style ?? textTheme.bodyMedium),
          ),
        ],
      ),
    );

    return [
      if (sale.isVoided) ...[
        Text(
          l10n.cashVoided(sale.voidReason ?? ''),
          key: const Key('sale-voided'),
          style: textTheme.titleSmall?.copyWith(color: AppColors.danger),
        ),
        const SizedBox(height: 8),
      ],
      for (final line in sale.lines)
        row('${line.quantity} × ${line.name}\n${format(line.unitPrice)}', format(line.amount)),
      row(l10n.total, format(sale.total), style: textTheme.titleMedium),
      const Divider(height: 28, color: AppColors.line),
      row(l10n.shopSoldTo, sale.buyer?.name ?? l10n.shopWalkIn),
      if (sale.invoiceNumber case final invoice?) row(l10n.shopHowPaid, l10n.shopOnInvoice(invoice)),
      for (final payment in sale.payments)
        row(
          l10n.receiptNumberTitle(payment.receiptNumber),
          [
            paymentMethodName(l10n, payment.method),
            format(payment.amount),
            if (payment.voided) l10n.shopVoided,
          ].join(' · '),
        ),
      row(l10n.shopSoldOn, ref.watch(dateTextProvider).date(sale.soldOn)),
      row(l10n.shopSoldBy, sale.soldBy),
      row(l10n.invoiceBranch, sale.branchName),
      const SizedBox(height: 16),
      if (sale.buyer case final buyer?)
        OutlinedButton.icon(
          key: const Key('sale-member'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => unawaited(context.push(StaffRoutes.member(buyer.id))),
          icon: const Icon(Icons.person_rounded, size: 18),
          label: Text(l10n.memberOpenPage),
        ),
      if (!sale.isVoided && ref.watch(deskRolesProvider).mayCancel)
        TextButton.icon(
          key: const Key('void-sale'),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => _void(context, ref, sale),
          icon: const Icon(Icons.block_rounded, size: 18),
          label: Text(l10n.shopVoid),
        ),
    ];
  }
}
