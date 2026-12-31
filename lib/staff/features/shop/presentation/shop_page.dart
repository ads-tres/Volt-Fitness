import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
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
        appBar: AppBar(
          title: Text(l10n.shopTitle),
          bottom: TabBar(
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
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          if (ref.watch(deskRolesProvider).maySell && ref.watch(deskPackageProvider).starts(DeskFeature.shop)) ...[
            FilledButton.icon(
              key: const Key('sell-products'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => unawaited(sellProducts(context)),
              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
              label: Text(l10n.shopSell),
            ),
            const SizedBox(height: 12),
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
          if (sales.items.isEmpty && !sales.isLoading && sales.failure == null)
            Text(l10n.shopSalesNone, style: textTheme.bodyMedium),
          for (final sale in sales.items)
            ListTile(
              key: Key('sale-${sale.id}'),
              contentPadding: EdgeInsets.zero,
              onTap: () => unawaited(context.push(StaffRoutes.shopSale(sale.id))),
              title: Text(saleItems(sale)),
              subtitle: Text(
                [
                  '${sale.number} · ${sale.buyer?.name ?? l10n.shopWalkIn} · ${dates.date(sale.soldOn)}',
                  '${sale.branchName} · ${saleHowPaid(l10n, sale)}',
                  if (sale.isVoided) l10n.cashVoided(sale.voidReason ?? ''),
                ].join('\n'),
              ),
              trailing: Text(
                sale.total.format(languageCode),
                style: textTheme.titleSmall?.copyWith(
                  color: sale.isVoided ? AppColors.textSecondary : null,
                  decoration: sale.isVoided ? TextDecoration.lineThrough : null,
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
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: switch (stock) {
          AsyncData(value: []) => [Text(l10n.shopNoProducts, style: Theme.of(context).textTheme.bodyMedium)],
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
        OutlinedButton.icon(
          key: const Key('receive-delivery'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _receive(branch, products),
          icon: const Icon(Icons.local_shipping_outlined, size: 18),
          label: Text(l10n.shopReceive),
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
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(l10n.shopNothingLow, style: textTheme.bodyMedium),
        ),
      for (final product in shown)
        ListTile(
          key: Key('stock-${product.id}'),
          contentPadding: EdgeInsets.zero,
          title: Text('${product.name} · ${product.price.format(languageCode)}'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final at in product.branches) Text('${at.name}: ${l10n.shopLeft(at.inStock)}'),
              if (product.isRunningLow)
                Text(
                  l10n.shopRunningLow,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          // Owners and managers count, as they void.
          trailing: roles.mayCancel && branch != null
              ? TextButton(
                  key: Key('count-stock-${product.id}'),
                  onPressed: () => _count(branch, product),
                  child: Text(l10n.shopCount),
                )
              : null,
        ),
    ];
  }
}
