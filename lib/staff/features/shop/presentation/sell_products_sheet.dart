import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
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
      for (final product in products)
        LineRow(
          key: Key('product-${product.id}'),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: textTheme.titleSmall),
                    Text(
                      '${product.price.format(languageCode)} · ${l10n.shopLeft(product.leftAt(_branch.id))}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              QuantityStepper(
                name: product.id,
                quantity: _quantities[product.id] ?? 0,
                most: full && !_quantities.containsKey(product.id) ? 0 : _most(product),
                mayBeNone: true,
                onChanged: _selling ? null : (many) => _change(() => _quantities[product.id] = many),
                onRemove: _selling ? null : () => _change(() => _quantities.remove(product.id)),
              ),
            ],
          ),
        ),
      const SizedBox(height: 16),
      ..._payment(context),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(child: Text(l10n.total, style: textTheme.titleSmall)),
          Text(_total(products).format(languageCode), key: const Key('sale-total'), style: textTheme.displaySmall),
        ],
      ),
    ];
  }

  Money _total(List<StockItem> products) => Money(
    products.fold(0, (minor, product) => minor + product.price.amountMinor * (_quantities[product.id] ?? 0)),
    products.firstOrNull?.price.currency ?? 'ETB',
  );

  List<Widget> _payment(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final buyer = _buyer;
    return [
      if (widget.member == null) ...[
        FormChoice<bool>(
          title: l10n.shopBuyer,
          options: [(false, l10n.shopWalkIn), (true, buyer?.name ?? l10n.shopChooseMember)],
          selected: buyer != null,
          onSelected: _selling
              ? null
              : (isMember) {
                  if (isMember) return unawaited(_chooseMember());
                  _change(() {
                    _buyer = null;
                    // A walk-in pays now.
                    _method ??= DeskPaymentMethod.cash;
                  });
                },
        ),
        const SizedBox(height: 16),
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
        FieldLabel(
          l10n.payReference,
          child: TextField(
            key: const Key('sale-reference'),
            controller: _reference,
            enabled: !_selling,
            maxLength: 100,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => _change(() {}),
            decoration: InputDecoration(
              helperText: l10n.payReferenceHelp,
              counterText: '',
              prefixIcon: const Icon(VoltIcons.number),
              errorText: _fieldErrors['reference']?.firstOrNull,
              errorMaxLines: 3,
            ),
          ),
        ),
      ],
      if (_method == null) ...[
        const SizedBox(height: 12),
        Text(l10n.dueDate, style: textTheme.labelLarge),
        const SizedBox(height: 8),
        DayField(
          key: const Key('sale-due'),
          text: _dueOn == null ? l10n.deskInvoiceNoDueDate : ref.watch(dateTextProvider).weekdayDate(_dueOn!),
          hasError: _fieldErrors['due_on'] != null,
          onTap: _selling ? null : _pickDueDay,
          clearTooltip: l10n.deskInvoiceNoDueDate,
          onClear: _dueOn == null || _selling ? null : () => _change(() => _dueOn = null),
        ),
        if (_fieldErrors['due_on']?.firstOrNull case final error?)
          Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.attention)),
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
    );
  }
}
