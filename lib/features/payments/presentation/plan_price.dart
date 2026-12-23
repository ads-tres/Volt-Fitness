import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/money.dart';
import '../../../core/time/date_text.dart';
import '../data/billing_repository.dart';
import '../domain/billing.dart';

/// What the member pays for [plan], bold; when that is less than the list
/// price, the list price struck through and a tag naming why ("Student", or
/// the code).
class PlanPrice extends ConsumerWidget {
  const PlanPrice({super.key, required this.plan, this.style});

  final Plan plan;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final pays = Text(
      plan.pays.format(languageCode),
      style: (style ?? textTheme.titleLarge)?.copyWith(fontWeight: FontWeight.w700),
    );
    if (plan.yourPrice == null) return pays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              plan.price.format(languageCode),
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            if (plan.discountName case final name?)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.brand.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Text(
                    name,
                    style: textTheme.labelMedium?.copyWith(color: context.brand.primary, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
        pays,
      ],
    );
  }
}

/// "Have a promo code?": a field to apply one to every plan, training
/// package and class pass, then a chip with the code to remove it. The
/// API's refusal shows under the field. Above it, the codes the gym gave
/// this member that cover [kind], to apply with a tap (ADR 0061).
class PromoCodeField extends ConsumerStatefulWidget {
  const PromoCodeField({super.key, required this.kind});

  final PromoKind kind;

  @override
  ConsumerState<PromoCodeField> createState() => _PromoCodeFieldState();
}

class _PromoCodeFieldState extends ConsumerState<PromoCodeField> {
  final _code = TextEditingController();
  bool _open = false;
  bool _applying = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply([String? code]) async {
    setState(() {
      _applying = true;
      _error = null;
    });
    try {
      await ref.read(promoCodeProvider.notifier).apply(code ?? _code.text);
      if (!mounted) return;
      _code.clear();
      setState(() => _open = false);
    } on ValidationFailure catch (failure) {
      if (mounted) setState(() => _error = failure.fieldErrors['promo_code']?.firstOrNull ?? failure.message);
    } on Failure {
      if (mounted) setState(() => _error = context.l10n.errorNetwork);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final applied = ref.watch(promoCodeProvider);
    if (applied != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          key: const Key('promo-code-applied'),
          avatar: const Icon(Icons.local_offer_rounded, size: 18),
          label: Text(l10n.promoCodeApplied(applied)),
          onDeleted: ref.read(promoCodeProvider.notifier).remove,
          deleteButtonTooltipMessage: l10n.promoCodeRemove,
        ),
      );
    }
    final mine = [
      for (final code in ref.watch(memberPromoCodesProvider).value ?? const <MemberPromoCode>[])
        if (code.covers(widget.kind)) code,
    ];
    final field = !_open
        ? Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _open = true),
              icon: const Icon(Icons.local_offer_outlined, size: 18),
              label: Text(l10n.promoCodeAsk),
              style: TextButton.styleFrom(foregroundColor: AppColors.ink, padding: EdgeInsets.zero),
            ),
          )
        : _typed(context);
    if (mine.isEmpty) return field;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    return Column(
      key: const Key('my-promo-codes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.promoYourCodes, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final code in mine)
              ActionChip(
                key: Key('my-code-${code.code}'),
                avatar: const Icon(Icons.local_offer_rounded, size: 18),
                label: Text(
                  [
                    code.code,
                    l10n.promoOff(promoDiscountText(code, languageCode)),
                    if (code.endsOn case final endsOn?) l10n.promoUntil(dates.dayMonth(endsOn)),
                  ].join(' · '),
                ),
                onPressed: _applying ? null : () => unawaited(_apply(code.code)),
              ),
          ],
        ),
        if (_error case final error? when !_open) ...[
          const SizedBox(height: 6),
          Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
        ],
        const SizedBox(height: 4),
        field,
      ],
    );
  }

  Widget _typed(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: const Key('promo-code'),
            controller: _code,
            autofocus: true,
            enabled: !_applying,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(hintText: l10n.promoCodeHint, errorText: _error, errorMaxLines: 3),
            onSubmitted: (_) => unawaited(_apply()),
          ),
        ),
        const SizedBox(width: 10),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: FilledButton(
            onPressed: _applying ? null : () => unawaited(_apply()),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(l10n.promoCodeApply),
          ),
        ),
      ],
    );
  }
}

/// "15%", or an amount off such as "200" as "200.00 ETB".
String promoDiscountText(MemberPromoCode code, String languageCode) {
  final discount = code.discount.trim();
  if (code.isPercent) return discount;
  final minor = ((double.tryParse(discount.replaceAll(',', '')) ?? 0) * 100).round();
  return Money(minor, 'ETB').format(languageCode);
}
