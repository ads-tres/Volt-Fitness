import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/volt_icons.dart';
import '../../core/design/widgets/controls.dart';
import '../../core/localization/l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/money/money.dart';
import 'desk_settings.dart';

/// How a sale's price goes to the API, the same for a plan, training and a
/// class pass (its ADR 0058): a promo code, or a discount with its reason.
/// Without either, the member pays the best of their group's price and the
/// list price.
Map<String, Object?> salePriceToApi({String? promoCode, String? discount, String? discountReason}) {
  final code = promoCode?.trim() ?? '';
  final off = discount?.trim() ?? '';
  return {
    if (code.isNotEmpty) 'promo_code': code,
    if (off.isNotEmpty) ...{'discount': off, 'discount_reason': discountReason?.trim()},
  };
}

/// What is typed about a sale's price.
final class SalePriceEntry {
  final promoCode = TextEditingController();
  final discount = TextEditingController();
  final discountReason = TextEditingController();

  bool get hasPromoCode => promoCode.text.trim().isNotEmpty;
  bool get hasDiscount => discount.text.trim().isNotEmpty;

  /// The API's fields that show under one of [SalePriceFields].
  static const fields = {'promo_code', 'discount', 'discount_reason'};

  void dispose() {
    promoCode.dispose();
    discount.dispose();
    discountReason.dispose();
  }
}

/// The promo code, and for owners and managers ([mayDiscount]) a discount
/// instead, with why. [onChanged] runs as either is typed. A gym without
/// offers has no codes; [show] tells whether anything is left to type.
class SalePriceFields extends ConsumerWidget {
  const SalePriceFields({
    super.key,
    required this.entry,
    required this.enabled,
    required this.mayDiscount,
    required this.errors,
    required this.onChanged,
  });

  static bool show(WidgetRef ref, {required bool mayDiscount}) =>
      mayDiscount || ref.watch(deskPackageProvider).shows(DeskFeature.offers);

  final SalePriceEntry entry;
  final bool enabled;
  final bool mayDiscount;
  final Map<String, List<String>> errors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hasCodes = ref.watch(deskPackageProvider).shows(DeskFeature.offers);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasCodes)
          FieldLabel(
            l10n.sellPromoCode,
            child: TextField(
              key: const Key('sell-promo-code'),
              controller: entry.promoCode,
              enabled: enabled && !entry.hasDiscount,
              maxLength: 30,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(
                hintText: l10n.sellPromoCodeHint,
                counterText: '',
                prefixIcon: const Icon(VoltIcons.offer),
                errorText: errors['promo_code']?.firstOrNull,
              ),
            ),
          ),
        if (mayDiscount) ...[
          if (hasCodes) const SizedBox(height: 12),
          FieldLabel(
            l10n.sellDiscount,
            child: TextField(
              key: const Key('sell-discount'),
              controller: entry.discount,
              enabled: enabled && !entry.hasPromoCode,
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(
                hintText: l10n.sellDiscountHint,
                helperText: l10n.sellDiscountHelp,
                prefixIcon: const Icon(VoltIcons.percent),
                errorText: errors['discount']?.firstOrNull,
              ),
            ),
          ),
          if (entry.hasDiscount) ...[
            const SizedBox(height: 12),
            FieldLabel(
              l10n.sellDiscountReason,
              child: TextField(
                key: const Key('sell-discount-reason'),
                controller: entry.discountReason,
                enabled: enabled,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(counterText: '', errorText: errors['discount_reason']?.firstOrNull),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// A titled part of a sale's sheet.
class SaleSection extends StatelessWidget {
  const SaleSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

/// One thing to choose to sell, with its price. [badge] sits by its name.
class SaleChoice extends ConsumerWidget {
  const SaleChoice({
    super.key,
    required this.name,
    required this.details,
    required this.price,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String name;
  final String details;
  final Money price;
  final bool selected;
  final VoidCallback? onTap;
  final String? badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return ChoiceRow(
      title: name,
      subtitle: [details, ?badge].join('\n'),
      selected: selected,
      onTap: onTap,
      trailing: Text(price.format(ref.watch(languageCodeProvider)), style: textTheme.titleSmall),
    );
  }
}
