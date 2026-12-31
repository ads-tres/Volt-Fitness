import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/files/share_file.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/discount_text.dart';
import '../../payments/data/billing_repository.dart';
import '../data/referrals_repository.dart';
import '../domain/referrals.dart';

/// Refer a friend (ADR 0076): what each side gets, the member's link to
/// share and code to say at the desk, and how many friends came of it.
class ReferPage extends ConsumerWidget {
  const ReferPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(referralsProvider.future),
          child: ListView(
            key: const Key('refer'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: l10n.referTitle,
              ),
              const SizedBox(height: 20),
              ...switch (ref.watch(referralsProvider)) {
                AsyncData(:final value) when value.isOffered => [_Offer(referrals: value, code: value.code!)],
                // The gym turned it off since the card showed.
                AsyncData() => [
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      l10n.referOff(context.brand.name),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
                AsyncError(:final error) => [
                  LoadFailedCard(
                    failure: error is Failure ? error : const UnexpectedFailure(),
                    onRetry: () => ref.invalidate(referralsProvider),
                  ),
                ],
                _ => const [
                  Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Offer extends ConsumerWidget {
  const _Offer({required this.referrals, required this.code});

  final Referrals referrals;
  final String code;

  void _copy(BuildContext context, String text) {
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.referCopied)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final gym = context.brand.name;

    final off = switch (referrals.friendGets) {
      final gift? => discountText(gift.discount, languageCode),
      null => null,
    };

    Future<void> share() => ref.read(fileSharerProvider).shareText(switch ((referrals.link, off)) {
      (final link?, final off?) => l10n.referShareTextOff(gym, off, link, code),
      (final link?, null) => l10n.referShareText(gym, link, code),
      (null, final off?) => l10n.referShareCodeTextOff(gym, off, code),
      (null, null) => l10n.referShareCodeText(gym, code),
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              if (referrals.youGet case final gift?)
                _Gift(
                  key: const Key('you-get'),
                  icon: Icons.card_giftcard_rounded,
                  title: l10n.referYouGet,
                  discount: l10n.promoOff(discountText(gift.discount, languageCode)),
                  when: l10n.referYouGetWhen(gift.days),
                ),
              if (referrals.friendGets case final gift?)
                _Gift(
                  key: const Key('friend-gets'),
                  icon: Icons.waving_hand_rounded,
                  title: l10n.referFriendGets,
                  discount: l10n.promoOff(discountText(gift.discount, languageCode)),
                  when: l10n.referFriendGetsWhen(gift.days),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        SectionHeader(l10n.referYourCode),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    // Read out letter by letter at the desk.
                    child: Text(
                      code,
                      key: const Key('invite-code'),
                      style: textTheme.headlineMedium?.copyWith(letterSpacing: 4),
                    ),
                  ),
                  IconButton(
                    key: const Key('copy-code'),
                    tooltip: l10n.referCopyCode,
                    onPressed: () => _copy(context, code),
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                referrals.link == null ? l10n.referHowCode : l10n.referHow,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const Key('share-link'),
                onPressed: () => unawaited(share()),
                icon: const Icon(Icons.ios_share_rounded, size: 20),
                label: Text(referrals.link == null ? l10n.referShareCode : l10n.referShare, textAlign: TextAlign.center),
              ),
              if (referrals.link case final link?) ...[
                const SizedBox(height: 4),
                TextButton.icon(
                  key: const Key('copy-link'),
                  onPressed: () => _copy(context, link),
                  icon: const Icon(Icons.link_rounded, size: 20),
                  label: Text(l10n.referCopyLink),
                  style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        SectionHeader(
          l10n.referYourFriends,
          action: referrals.earned == 0
              ? null
              : TextButton(
                  key: const Key('see-codes'),
                  onPressed: () {
                    ref.invalidate(memberPromoCodesProvider);
                    context.go(AppRoutes.payments);
                  },
                  child: Text(l10n.referSeeCodes),
                ),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              _Count(key: const Key('friends-invited'), label: l10n.referInvited, count: referrals.invited),
              _Count(key: const Key('friends-joined'), label: l10n.referJoined, count: referrals.joined),
              if (referrals.youGet != null || referrals.earned > 0)
                _Count(key: const Key('codes-earned'), label: l10n.referEarned, count: referrals.earned),
            ],
          ),
        ),
      ],
    );
  }
}

/// What one side gets, and when.
class _Gift extends StatelessWidget {
  const _Gift({super.key, required this.icon, required this.title, required this.discount, required this.when});

  final IconData icon;
  final String title;
  final String discount;
  final String when;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon: icon),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              Text(discount, style: textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(when, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({super.key, required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          const SizedBox(width: 12),
          Text('$count', style: textTheme.titleMedium),
        ],
      ),
    );
  }
}
