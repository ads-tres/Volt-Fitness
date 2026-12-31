import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/desk_shop_repository.dart';
import '../domain/desk_shop.dart';
import 'count_stock_sheet.dart';
import 'delivery_sheet.dart';
import 'sell_products_sheet.dart';

/// "2 × Water 500 ml, 1 × Protein bar".
String saleItems(ShopSale sale) => sale.lines.map((line) => '${line.quantity} × ${line.name}').join(', ');

/// "Cash", or "On invoice INV-5".
String saleHowPaid(AppLocalizations l10n, ShopSale sale) => switch (sale.invoiceNumber) {
  final invoice? => l10n.shopOnInvoice(invoice),
  null => sale.payments.map((payment) => paymentMethodName(l10n, payment.method)).toSet().join(', '),
};

/// The desk shop: its sales, and what is on the shelf. Owners, managers and
/// receptionists sell and receive deliveries; accountants look.
class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: PageBar(
          title: l10n.shopTitle,
          bottom: PageTabs(
            tabs: [
              Tab(text: l10n.shopSales),
              Tab(text: l10n.shopStock),
            ],
          ),
        ),
        body: const TabBarView(children: [_Sales(), _Stock()]),
      ),
    );
  }
}

class _Sales extends ConsumerStatefulWidget {
  const _Sales();

  @override
  ConsumerState<_Sales> createState() => _SalesState();
}

class _SalesState extends ConsumerState<_Sales> {
  var _filter = ShopSaleFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final provider = shopSalesProvider(_filter);
    final sales = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (ref.watch(deskRolesProvider).maySell && ref.watch(deskPackageProvider).starts(DeskFeature.shop)) ...[
            PrimaryButton(
              key: const Key('sell-products'),
              label: l10n.shopSell,
              icon: VoltIcons.bag,
              onPressed: () => unawaited(sellProducts(context)),
            ),
            const SizedBox(height: 14),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final filter in ShopSaleFilter.values)
                ChoiceChip(
                  key: Key('sales-${filter.name}'),
                  label: Text(switch (filter) {
                    ShopSaleFilter.all => l10n.cashAll,
                    ShopSaleFilter.walkIns => l10n.shopWalkIns,
                    ShopSaleFilter.voided => l10n.shopVoided,
                  }),
                  selected: _filter == filter,
                  onSelected: (_) => setState(() => _filter = filter),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (sales.items.isEmpty && !sales.isLoading && sales.failure == null) EmptyNote(l10n.shopSalesNone),
          for (final sale in sales.items)
            LineRow(
              key: Key('sale-${sale.id}'),
              padding: const EdgeInsets.symmetric(vertical: 13),
              onTap: () => unawaited(context.push(StaffRoutes.shopSale(sale.id))),
              child: EndRow(
                start: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sale.buyer?.name ?? l10n.shopWalkIn, style: textTheme.titleSmall),
                    Text(saleItems(sale), style: textTheme.bodySmall),
                    Text(
                      '${sale.number} · ${sale.branchName} · ${saleHowPaid(l10n, sale)}',
                      style: textTheme.bodySmall,
                    ),
                    if (sale.isVoided) StatusText.attention(l10n.cashVoided(sale.voidReason ?? '')),
                  ],
                ),
                end: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      sale.total.format(languageCode),
                      textAlign: TextAlign.end,
                      style: textTheme.titleSmall?.copyWith(
                        color: sale.isVoided ? AppColors.textSecondary : null,
                        decoration: sale.isVoided ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(dates.date(sale.soldOn), textAlign: TextAlign.end, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ...pagedFooter(context, sales, notifier.loadMore, notifier.refresh),
        ],
      ),
    );
  }
}

class _Stock extends ConsumerStatefulWidget {
  const _Stock();

  @override
  ConsumerState<_Stock> createState() => _StockState();
}

class _StockState extends ConsumerState<_Stock> {
  var _onlyLow = false;

  void _say(String message) {
    reloadShop(ref.invalidate);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _receive(DeskBranch branch, List<StockItem> products) async {
    final came = await showDeliverySheet(context, branch, products);
    if (came != null && mounted) _say(context.l10n.shopReceived(came));
  }

  Future<void> _count(DeskBranch branch, StockItem product) async {
    final count = await showCountStockSheet(context, branch, product);
    if (count == null || !mounted) return;
    final l10n = context.l10n;
    _say(l10n.shopCountDone(count.counted, stockDifference(l10n, count.difference)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stock = ref.watch(deskStockProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(deskStockProvider.future).then((_) {}, onError: (_) {}),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: switch (stock) {
          AsyncData(value: []) => [EmptyNote(l10n.shopNoProducts)],
          AsyncData(:final value) => _products(context, value),
          AsyncError(:final error) => [
            LoadFailedCard(
              failure: error is Failure ? error : const UnexpectedFailure(),
              onRetry: () => ref.invalidate(deskStockProvider),
            ),
          ],
          _ => const [listLoading],
        },
      ),
    );
  }

  List<Widget> _products(BuildContext context, List<StockItem> products) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final roles = ref.watch(deskRolesProvider);
    final branch = switch (ref.watch(deskSessionProvider)) {
      DeskSignedIn(:final branch?) => branch,
      _ => null,
    };
    final shown = [
      for (final product in products)
        if (!_onlyLow || product.isRunningLow) product,
    ];
    return [
      if (roles.maySell && branch != null && ref.watch(deskPackageProvider).starts(DeskFeature.shop)) ...[
        PrimaryButton(
          key: const Key('receive-delivery'),
          label: l10n.shopReceive,
          icon: VoltIcons.truck,
          tone: ButtonTone.quiet,
          onPressed: () => _receive(branch, products),
        ),
        const SizedBox(height: 12),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: FilterChip(
          key: const Key('stock-low'),
          label: Text(l10n.shopRunningLow),
          selected: _onlyLow,
          onSelected: (on) => setState(() => _onlyLow = on),
        ),
      ),
      if (shown.isEmpty) EmptyNote(l10n.shopNothingLow),
      for (final product in shown)
        LineRow(
          key: Key('stock-${product.id}'),
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: textTheme.titleSmall),
                    Text(product.price.format(languageCode), style: textTheme.bodySmall),
                    for (final at in product.branches)
                      Text(
                        product.branches.length == 1
                            ? l10n.shopLeft(at.inStock)
                            : '${at.name}: ${l10n.shopLeft(at.inStock)}',
                        style: textTheme.bodyMedium,
                      ),
                    if (product.isRunningLow) StatusText.attention(l10n.shopRunningLow),
                  ],
                ),
              ),
              // Owners and managers count, as they void.
              if (roles.mayCancel && branch != null) ...[
                const SizedBox(width: 12),
                PrimaryButton(
                  key: Key('count-stock-${product.id}'),
                  label: l10n.shopCount,
                  tone: ButtonTone.quiet,
                  compact: true,
                  onPressed: () => _count(branch, product),
                ),
              ],
            ],
          ),
        ),
    ];
  }
}
