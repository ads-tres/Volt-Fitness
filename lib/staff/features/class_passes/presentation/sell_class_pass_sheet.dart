import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/paged_list.dart';
import '../../../core/sale_price.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_class_passes_repository.dart';
import '../domain/desk_class_pass.dart';

/// Sells [member] a class pass at the desk's branch, then opens the payment
/// sheet for what is due on it. A pass covering [forClassType] is chosen
/// first. [onChanged] runs once it is sold, and again once it is paid. True
/// when one was sold.
Future<bool> showSellClassPassSheet(
  BuildContext context,
  PayingMember member, {
  int? forClassType,
  VoidCallback? onChanged,
}) async {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  final sold = await showModalBottomSheet<DeskClassPass>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => _SellClassPassSheet(member: member, forClassType: forClassType),
  );
  if (sold == null) return false;
  onChanged?.call();
  if (!context.mounted) return true;
  final container = ProviderScope.containerOf(context, listen: false);
  final dates = container.read(dateTextProvider);
  final done = context.l10n.sellDone(
    sold.name,
    member.name,
    dates.date(sold.startsOn),
    dates.date(sold.endsOn),
    sold.price.format(container.read(languageCodeProvider)),
  );
  if (sold.balanceDue.amountMinor > 0) {
    // The payment sheet says it was sold, and takes what is due.
    await showTakePaymentSheet(
      context,
      member,
      onPaid: () => onChanged?.call(),
      payFor: (DueKind.classPass, sold.id),
      note: done,
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }
  return true;
}

/// "Every class" or "Only Yoga, Zumba".
String deskPassCovers(AppLocalizations l10n, {required bool everyClass, required Iterable<String> classNames}) =>
    everyClass ? l10n.classPassEveryClass : l10n.classPassOnly(classNames.join(', '));

class _SellClassPassSheet extends ConsumerStatefulWidget {
  const _SellClassPassSheet({required this.member, this.forClassType});

  final PayingMember member;
  final int? forClassType;

  @override
  ConsumerState<_SellClassPassSheet> createState() => _SellClassPassSheetState();
}

class _SellClassPassSheetState extends ConsumerState<_SellClassPassSheet> {
  final _price = SalePriceEntry();
  int? _typeId;
  var _selling = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _clearErrors() {
    _fieldErrors = const {};
    _error = null;
  }

  Future<void> _sell(DeskClassPassType type) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _selling = true;
      _clearErrors();
    });
    try {
      final sold = await ref
          .read(deskClassPassesRepositoryProvider)
          .sell(
            widget.member.id,
            type.id,
            promoCode: _price.promoCode.text,
            discount: _price.discount.text,
            discountReason: _price.discountReason.text,
          );
      navigator.pop(sold);
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _selling = false;
        _fieldErrors = fields;
        // The price's refusals show under their own fields.
        _error = fields.keys.any(SalePriceEntry.fields.contains) ? null : refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.deskSellClassPassTitle(widget.member.name), style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(l10n.deskSellClassPassBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              ...switch (ref.watch(deskClassPassTypesProvider)) {
                AsyncData(value: []) => [
                  const SizedBox(height: 16),
                  Text(l10n.deskNoClassPasses, style: textTheme.bodyMedium),
                ],
                AsyncData(:final value) => _choices(value),
                AsyncError(:final error) => [
                  const SizedBox(height: 16),
                  LoadFailedCard(
                    failure: error is Failure ? error : const UnexpectedFailure(),
                    onRetry: () => ref.invalidate(deskClassPassTypesProvider),
                  ),
                ],
                _ => const [listLoading],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _choices(List<DeskClassPassType> types) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final forClass = widget.forClassType;
    final chosen =
        types.where((type) => type.id == _typeId).firstOrNull ??
        types.where((type) => forClass != null && type.covers(forClass)).firstOrNull ??
        types.first;
    final price = chosen.price.format(ref.watch(languageCodeProvider));
    return [
      SaleSection(
        icon: Icons.confirmation_number_outlined,
        title: l10n.deskClassPass,
        children: [
          for (final type in types)
            SaleChoice(
              key: Key('pass-type-${type.id}'),
              name: type.name,
              details: [
                l10n.classPassSummary(type.classesCount, type.validDays),
                deskPassCovers(
                  l10n,
                  everyClass: type.coversEveryClass,
                  classNames: type.classTypes.map((each) => each.name),
                ),
              ].join('\n'),
              price: type.price,
              selected: type == chosen,
              onTap: _selling
                  ? null
                  : () => setState(() {
                      _typeId = type.id;
                      _clearErrors();
                    }),
            ),
        ],
      ),
      if (SalePriceFields.show(ref, mayDiscount: ref.watch(deskRolesProvider).mayCancel))
        SaleSection(
          icon: Icons.sell_rounded,
          title: l10n.sellPrice,
          children: [
            SalePriceFields(
              entry: _price,
              enabled: !_selling,
              // Owners and managers, who also cancel.
              mayDiscount: ref.watch(deskRolesProvider).mayCancel,
              errors: _fieldErrors,
              onChanged: () => setState(_clearErrors),
            ),
          ],
        ),
      const SizedBox(height: 16),
      Text(
        _price.hasDiscount
            ? l10n.sellSummaryDiscount(chosen.name, widget.member.name, price)
            : l10n.sellSummary(chosen.name, widget.member.name, price),
        style: textTheme.titleSmall,
      ),
      if (_error case final error?) ...[
        const SizedBox(height: 12),
        Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
      ],
      const SizedBox(height: 20),
      PrimaryButton(
        key: const Key('confirm-sell-pass'),
        label: l10n.deskSellClassPass,
        isLoading: _selling,
        onPressed: _selling ? null : () => _sell(chosen),
      ),
    ];
  }
}
