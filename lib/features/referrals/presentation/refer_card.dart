import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/discount_text.dart';
import '../data/referrals_repository.dart';

/// The home screen's way to invite a friend, with what each side gets.
/// Nothing while the gym gives nothing for it, or until it loads.
class ReferCard extends ConsumerWidget {
  const ReferCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referrals = ref.watch(referralsProvider).value;
    if (referrals == null || !referrals.isOffered) return const SizedBox.shrink();
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final brand = context.brand;
    final languageCode = ref.watch(languageCodeProvider);
    final offer = switch ((referrals.youGet, referrals.friendGets)) {
      (final you?, final friend?) => l10n.referCardBoth(
        discountText(you.discount, languageCode),
        discountText(friend.discount, languageCode),
      ),
      (final you?, null) => l10n.referCardYou(discountText(you.discount, languageCode)),
      (null, final friend?) => l10n.referCardFriend(discountText(friend.discount, languageCode)),
      (null, null) => null,
    };

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: AppCard(
        key: const Key('refer-card'),
        padding: const EdgeInsets.all(14),
        onTap: () => context.go(AppRoutes.refer),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: brand.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadii.tile),
              ),
              child: Icon(Icons.card_giftcard_rounded, color: brand.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.referTitle, style: textTheme.titleSmall),
                  if (offer != null) Text(offer, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: brand.primary),
          ],
        ),
      ),
    );
  }
}
