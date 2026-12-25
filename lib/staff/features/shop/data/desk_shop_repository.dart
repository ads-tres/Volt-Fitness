import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../domain/desk_shop.dart';

Money _money(Map<String, dynamic> json, String key) => Money.fromJson(json.field<Map<String, dynamic>>(key));

/// A product with its stock, as `GET stock` lists it.
StockItem stockItemFromJson(Map<String, dynamic> json) {
  final product = json.field<Map<String, dynamic>>('product');
  return StockItem(
    id: product.field<int>('id'),
    name: product.field<String>('name'),
    price: _money(product, 'price'),
    lowStockAt: product.optional<int>('low_stock_at') ?? 0,
    branches: [
      for (final branch in json.objects('branches'))
        (
          id: branch.field<int>('id'),
          name: branch.optional<String>('name') ?? '',
          inStock: branch.optional<int>('in_stock') ?? 0,
        ),
    ],
    isRunningLow: json.optional<bool>('running_low') ?? false,
  );
}

/// A sale from the staff API's `ShopSaleResource`.
ShopSale shopSaleFromJson(Map<String, dynamic> json) {
  final voided = json.optional<Map<String, dynamic>>('voided');
  return ShopSale(
    id: json.field<int>('id'),
    number: json.field<String>('number'),
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name') ?? '',
    soldOn: LocalDate.parse(json.field<String>('sold_on')),
    lines: [
      for (final line in json.objects('lines'))
        (
          name: line.optional<String>('description') ?? '',
          quantity: line.optional<int>('quantity') ?? 1,
          unitPrice: _money(line, 'unit_price'),
          amount: _money(line, 'amount'),
        ),
    ],
    total: _money(json, 'total'),
    payments: [
      for (final payment in json.objects('payments'))
        (
          receiptNumber: payment.optional<String>('receipt_number') ?? '',
          method: payment.optional<String>('method') ?? '',
          amount: _money(payment, 'amount'),
          voided: payment.optional<bool>('voided') ?? false,
        ),
    ],
    soldBy: json.optional<Map<String, dynamic>>('sold_by')?.optional<String>('name') ?? '',
    buyer: switch (json.optional<Map<String, dynamic>>('member')) {
      final member? => (
        id: member.field<int>('id'),
        name: member.optional<String>('full_name') ?? '',
        phone: member.optional<String>('phone') ?? '',
      ),
      null => null,
    },
    invoiceNumber: json.optional<Map<String, dynamic>>('invoice')?.optional<String>('number'),
    isVoided: voided != null,
    voidReason: voided?.optional<String>('reason'),
  );
}

/// The desk shop (the gym platform's ADR 0073): what is on the shelf at the
/// branches the staff member works at, deliveries and counts, and sales at
/// the desk's branch. Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s.
final class DeskShopRepository {
  const DeskShopRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  int get _branchId => switch (_session()) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };

  /// Every product on sale, by name.
  Future<List<StockItem>> stock() async {
    final response = await _api.get(_path('/stock'));
    return readResponse(
      () => [for (final item in (response! as Map<String, dynamic>).objects('data')) stockItemFromJson(item)],
    );
  }

  /// Adds what came in at the desk's branch, by product id.
  Future<void> receive(Map<int, int> quantities, {String note = ''}) => _api.post(
    _path('/stock/deliveries'),
    body: {'branch_id': _branchId, 'lines': _lines(quantities), if (note.trim().isNotEmpty) 'note': note.trim()},
  );

  /// Records how many of a product are on the shelf at the desk's branch.
  /// Answers the difference from what was expected: negative when some are
  /// missing.
  Future<int> count(int productId, int counted, {String note = ''}) async {
    final data = dataObject(
      await _api.post(
        _path('/stock/counts'),
        body: {
          'branch_id': _branchId,
          'product_id': productId,
          'counted': counted,
          if (note.trim().isNotEmpty) 'note': note.trim(),
        },
      ),
    );
    return readResponse(() => data.field<int>('difference'));
  }

  /// Sells products, by id, at the desk's branch to a member or, for null, a
  /// walk-in. Paid now by [method], or, for null, on an invoice the member
  /// pays later, by [dueOn] when there is one.
  Future<ShopSale> sell(
    Map<int, int> quantities, {
    required int? memberId,
    required DeskPaymentMethod? method,
    String reference = '',
    LocalDate? dueOn,
  }) async => _read(
    await _api.post(
      _path('/shop-sales'),
      body: {
        'branch_id': _branchId,
        'member_id': ?memberId,
        'lines': _lines(quantities),
        'how': method?.api ?? 'invoice',
        if (method?.hasReference ?? false) 'reference': reference.trim(),
        if (method == null) 'due_on': ?dueOn?.toIso(),
      },
    ),
  );

  /// Sales at the staff member's branches, newest first, 50 a page.
  Future<DeskPage<ShopSale>> sales(ShopSaleFilter filter, {int page = 1}) async => deskPageFromJson(
    await _api.get(
      _path('/shop-sales'),
      query: {
        ...switch (filter) {
          ShopSaleFilter.all => const {},
          ShopSaleFilter.walkIns => const {'walk_in': 1},
          ShopSaleFilter.voided => const {'voided': 1},
        },
        'page': page,
      },
    ),
    shopSaleFromJson,
  );

  Future<ShopSale> sale(int saleId) async => _read(await _api.get(_path('/shop-sales/$saleId')));

  /// Voids a sale, for owners and managers: its payment is voided or its
  /// invoice cancelled, and the products go back into stock.
  Future<ShopSale> voidSale(int saleId, {required String reason}) async =>
      _read(await _api.post(_path('/shop-sales/$saleId/void'), body: {'reason': reason.trim()}));

  static List<Map<String, int>> _lines(Map<int, int> quantities) => [
    for (final MapEntry(:key, :value) in quantities.entries) {'product_id': key, 'quantity': value},
  ];

  ShopSale _read(Object? response) => readResponse(() => shopSaleFromJson(dataObject(response)));
}

final deskShopRepositoryProvider = Provider<DeskShopRepository>(
  (ref) => DeskShopRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

final deskStockProvider = FutureProvider.autoDispose<List<StockItem>>(
  (ref) => ref.read(deskShopRepositoryProvider).stock(),
);

final class ShopSalePages extends PagedNotifier<ShopSale> {
  ShopSalePages(this.filter);

  final ShopSaleFilter filter;

  @override
  Future<DeskPage<ShopSale>> fetch(int page) => ref.read(deskShopRepositoryProvider).sales(filter, page: page);
}

final shopSalesProvider = NotifierProvider.autoDispose.family<ShopSalePages, PagedList<ShopSale>, ShopSaleFilter>(
  ShopSalePages.new,
);

final shopSaleProvider = FutureProvider.autoDispose.family<ShopSale, int>(
  (ref, saleId) => ref.read(deskShopRepositoryProvider).sale(saleId),
);

/// Loads the stock and the sales again with [invalidate], after a change to
/// either.
void reloadShop(void Function(ProviderOrFamily provider) invalidate) =>
    [deskStockProvider, shopSalesProvider, shopSaleProvider].forEach(invalidate);
