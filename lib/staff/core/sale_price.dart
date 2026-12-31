import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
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
          TextField(
            key: const Key('sell-promo-code'),
            controller: entry.promoCode,
            enabled: enabled && !entry.hasDiscount,
            maxLength: 30,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: l10n.sellPromoCode,
              hintText: l10n.sellPromoCodeHint,
              counterText: '',
              prefixIcon: const Icon(Icons.local_offer_outlined),
              errorText: errors['promo_code']?.firstOrNull,
            ),
          ),
        if (mayDiscount) ...[
          if (hasCodes) const SizedBox(height: 12),
          TextField(
            key: const Key('sell-discount'),
            controller: entry.discount,
            enabled: enabled && !entry.hasPromoCode,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: l10n.sellDiscount,
              hintText: l10n.sellDiscountHint,
              helperText: l10n.sellDiscountHelp,
              prefixIcon: const Icon(Icons.percent_rounded),
              errorText: errors['discount']?.firstOrNull,
            ),
          ),
          if (entry.hasDiscount) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('sell-discount-reason'),
              controller: entry.discountReason,
              enabled: enabled,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.sellDiscountReason,
                counterText: '',
                errorText: errors['discount_reason']?.firstOrNull,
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
  const SaleSection({super.key, required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
          ],
        ),
        const SizedBox(height: 10),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.canvasTop : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(color: selected ? AppColors.ink : AppColors.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: selected ? AppColors.ink : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(name, style: textTheme.titleSmall),
                          if (badge case final badge?)
                            Text(badge, style: textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                      Text(details, style: textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(price.format(ref.watch(languageCodeProvider)), style: textTheme.titleSmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
