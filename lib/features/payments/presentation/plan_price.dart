import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/discount_text.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/date_text.dart';
import '../data/billing_repository.dart';
import '../domain/billing.dart';

/// What the member pays for [plan], and under it what [each] comes to, such
/// as "50 ETB a day". When they pay less than the list price, that is struck
/// through, with why under it: "Student", or the code.
class PlanPrice extends ConsumerWidget {
  const PlanPrice({super.key, required this.plan, this.each});

  final Plan plan;

  /// "50 ETB a day" or "350 ETB a session".
  final String? each;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    const figures = [FontFeature.tabularFigures()];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (plan.yourPrice != null)
          Text(
            plan.price.format(languageCode),
            style: textTheme.bodySmall?.copyWith(decoration: TextDecoration.lineThrough, fontFeatures: figures),
          ),
        Text(plan.pays.format(languageCode), style: textTheme.titleSmall?.copyWith(fontFeatures: figures)),
        if (plan.yourPrice != null && plan.discountName != null)
          StatusText.success(plan.discountName!, textAlign: TextAlign.end)
        else if (each case final each?) ...[
          const SizedBox(height: 1),
          Text(
            each,
            textAlign: TextAlign.end,
            style: textTheme.bodySmall?.copyWith(fontFeatures: figures),
          ),
        ],
      ],
    );
  }
}

/// "Have a promo code?": a field to apply one to every plan, training
/// package and class pass, then a chip with the code to remove it. The
/// API's refusal shows under the field. Above it, the codes the gym gave
/// this member that cover [kind], to apply with a tap (ADR 0061). Nothing at
/// a gym without offers.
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
    if (!ref.watch(gymShowsProvider(GymFeature.offers))) return const SizedBox.shrink();
    final l10n = context.l10n;
    final applied = ref.watch(promoCodeProvider);
    if (applied != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          key: const Key('promo-code-applied'),
          avatar: const Icon(VoltIcons.offer, size: 18),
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
              icon: const Icon(VoltIcons.offer, size: 18),
              label: Text(l10n.promoCodeAsk),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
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
                avatar: const Icon(VoltIcons.offer, size: 18),
                label: Text(
                  [
                    code.code,
                    l10n.promoOff(discountText(code.discount, languageCode)),
                    if (code.endsOn case final endsOn?) l10n.promoUntil(dates.dayMonth(endsOn)),
                  ].join(' · '),
                ),
                onPressed: _applying ? null : () => unawaited(_apply(code.code)),
              ),
          ],
        ),
        if (_error case final error? when !_open) ...[
          const SizedBox(height: 6),
          Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.attention)),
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
          padding: const EdgeInsets.only(top: 5),
          child: PrimaryButton(
            label: l10n.promoCodeApply,
            tone: ButtonTone.second,
            compact: true,
            onPressed: _applying ? null : () => unawaited(_apply()),
          ),
        ),
      ],
    );
  }
}
