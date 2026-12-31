import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../../../core/quantity_stepper.dart';
import '../../desk/presentation/pick_member_sheet.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_shop_repository.dart';
import '../domain/desk_shop.dart';

/// Sells products from the desk's branch to [member], or, without one, to
/// whoever is chosen: a walk-in unless a member is. Says what was sold, and
/// runs [onSold] then.
Future<void> sellProducts(BuildContext context, {PayingMember? member, VoidCallback? onSold}) async {
  final sale = await showFormSheet<ShopSale>(context, _SellProductsSheet(member: member));
  if (sale == null) return;
  onSold?.call();
  if (!context.mounted) return;
  final container = ProviderScope.containerOf(context, listen: false);
  reloadShop(container.invalidate);
  final l10n = context.l10n;
  final total = sale.total.format(container.read(languageCodeProvider));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(switch (sale.buyer) {
          final buyer? when sale.invoiceNumber != null => l10n.shopSoldLater(sale.number, total, buyer.name),
          _ => l10n.shopSold(sale.number, total),
        }),
      ),
    );
}

class _SellProductsSheet extends ConsumerStatefulWidget {
  const _SellProductsSheet({this.member});

  /// Who buys, or null to choose.
  final PayingMember? member;

  @override
  ConsumerState<_SellProductsSheet> createState() => _SellProductsSheetState();
}

class _SellProductsSheetState extends ConsumerState<_SellProductsSheet> {
  /// The API's limits: products on one sale, and of one on an invoice.
  static const _mostLines = 30;
  static const _mostOnAnInvoice = 99;

  /// How many of each product, by id, in the order they were added.
  final _quantities = <int, int>{};
  final _reference = TextEditingController();
  late PayingMember? _buyer = widget.member;

  /// Null is on an invoice, for a member to pay later.
  DeskPaymentMethod? _method = DeskPaymentMethod.cash;
  LocalDate? _dueOn;
  var _selling = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _fieldErrors = const {};
    _error = null;
  });

  DeskBranch get _branch => switch (ref.read(deskSessionProvider)) {
    DeskSignedIn(branch: final branch?) => branch,
    _ => const DeskBranch(id: 0, name: ''),
  };

  /// As many of [product] as one sale can take now.
  int _most(StockItem product) {
    final left = product.leftAt(_branch.id);
    return _method == null && left > _mostOnAnInvoice ? _mostOnAnInvoice : left;
  }

  Future<void> _chooseMember() async {
    final member = await showPickMemberSheet(context);
    if (member == null || !mounted) return;
    _change(() => _buyer = (id: member.id, name: member.name, phone: member.phone));
  }

  Future<void> _pickDueDay() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_dueOn ?? today.addDays(7)).toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked == null || !mounted) return;
    _change(() => _dueOn = LocalDate.of(picked));
  }

  Future<void> _sell() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    _change(() => _selling = true);
    try {
      navigator.pop(
        await ref
            .read(deskShopRepositoryProvider)
            .sell(_quantities, memberId: _buyer?.id, method: _method, reference: _reference.text, dueOn: _dueOn),
      );
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _selling = false;
        _fieldErrors = fields;
        _error = fields.keys.any(const {'reference', 'due_on'}.contains) ? null : refusalMessage(l10n, failure);
      });
      // Someone else may have sold the last one: show what is left now.
      if (fields.isNotEmpty) ref.invalidate(deskStockProvider);
    }
  }

  List<Widget> _products(BuildContext context, List<StockItem> products) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final full = _quantities.length >= _mostLines;
    return [
      Text(l10n.shopProducts, style: textTheme.titleSmall),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final product in products)
            ActionChip(
              key: Key('product-${product.id}'),
              label: Text(
                '${product.name} · ${product.price.format(languageCode)} · ${l10n.shopLeft(product.leftAt(_branch.id))}',
              ),
              // Tapping a product again adds one more of it.
              onPressed:
                  _selling ||
                      (_quantities[product.id] ?? 0) >= _most(product) ||
                      (full && !_quantities.containsKey(product.id))
                  ? null
                  : () => _change(() => _quantities.update(product.id, (many) => many + 1, ifAbsent: () => 1)),
            ),
        ],
      ),
      for (final MapEntry(key: id, value: quantity) in _quantities.entries)
        if (products.where((product) => product.id == id).firstOrNull case final product?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: textTheme.titleSmall),
                      Text(
                        Money(product.price.amountMinor * quantity, product.price.currency).format(languageCode),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                QuantityStepper(
                  name: id,
                  quantity: quantity,
                  most: _most(product),
                  onChanged: _selling ? null : (many) => _change(() => _quantities[id] = many),
                  onRemove: _selling ? null : () => _change(() => _quantities.remove(id)),
                ),
              ],
            ),
          ),
      const SizedBox(height: 16),
      ..._payment(context),
      const SizedBox(height: 16),
      Text(_total(context, products), key: const Key('sale-total'), style: textTheme.titleMedium),
    ];
  }

  String _total(BuildContext context, List<StockItem> products) {
    var minor = 0;
    var items = 0;
    for (final product in products) {
      final quantity = _quantities[product.id] ?? 0;
      minor += product.price.amountMinor * quantity;
      items += quantity;
    }
    final total = Money(minor, products.firstOrNull?.price.currency ?? 'ETB');
    return context.l10n.shopTotal(items, total.format(ref.watch(languageCodeProvider)));
  }

  List<Widget> _payment(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final buyer = _buyer;
    return [
      if (widget.member == null) ...[
        Text(l10n.shopBuyer, style: textTheme.titleSmall),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(buyer == null ? Icons.directions_walk_rounded : Icons.person_rounded),
          title: Text(buyer?.name ?? l10n.shopWalkIn),
          trailing: buyer == null
              ? TextButton(
                  key: const Key('choose-buyer'),
                  onPressed: _selling ? null : _chooseMember,
                  child: Text(l10n.shopChooseMember),
                )
              : IconButton(
                  key: const Key('clear-buyer'),
                  tooltip: l10n.shopWalkIn,
                  onPressed: _selling
                      ? null
                      : () => _change(() {
                          _buyer = null;
                          // A walk-in pays now.
                          _method ??= DeskPaymentMethod.cash;
                        }),
                  icon: const Icon(Icons.close_rounded),
                ),
        ),
        const SizedBox(height: 8),
      ],
      FormChoice<DeskPaymentMethod?>(
        title: l10n.shopHowPaid,
        options: [
          for (final method in DeskPaymentMethod.values) (method, paymentMethodName(l10n, method.api)),
          if (buyer != null && ref.watch(deskPackageProvider).starts(DeskFeature.invoices)) (null, l10n.shopPayLater),
        ],
        selected: _method,
        onSelected: _selling ? null : (method) => _change(() => _method = method),
      ),
      if (_method?.hasReference ?? false) ...[
        const SizedBox(height: 12),
        TextField(
          key: const Key('sale-reference'),
          controller: _reference,
          enabled: !_selling,
          maxLength: 100,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => _change(() {}),
          decoration: InputDecoration(
            labelText: l10n.payReference,
            helperText: l10n.payReferenceHelp,
            counterText: '',
            prefixIcon: const Icon(Icons.tag_rounded),
            errorText: _fieldErrors['reference']?.firstOrNull,
            errorMaxLines: 3,
          ),
        ),
      ],
      if (_method == null) ...[
        const SizedBox(height: 12),
        Text(l10n.dueDate, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('sale-due'),
          text: _dueOn == null ? l10n.deskInvoiceNoDueDate : ref.watch(dateTextProvider).weekdayDate(_dueOn!),
          hasError: _fieldErrors['due_on'] != null,
          onTap: _selling ? null : _pickDueDay,
          clearTooltip: l10n.deskInvoiceNoDueDate,
          onClear: _dueOn == null || _selling ? null : () => _change(() => _dueOn = null),
        ),
        if (_fieldErrors['due_on']?.firstOrNull case final error?)
          Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stock = ref.watch(deskStockProvider);
    return FormSheet(
      name: 'sale',
      title: l10n.shopSell,
      body: switch (widget.member) {
        final member? => l10n.shopSellToBody(member.name, _branch.name),
        null => l10n.shopSellBody(_branch.name),
      },
      saveLabel: l10n.shopSell,
      isSaving: _selling,
      onSave: _quantities.isEmpty ? null : _sell,
      error: _error,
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
    );
  }
}
