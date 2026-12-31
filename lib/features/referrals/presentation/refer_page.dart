import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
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

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(referralsProvider.future),
          child: ListView(
            key: const Key('refer'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(
                onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
                title: l10n.referTitle,
              ),
              const SizedBox(height: 12),
              ...switch (ref.watch(referralsProvider)) {
                AsyncData(:final value) when value.isOffered => [_Offer(referrals: value, code: value.code!)],
                // The gym turned it off since the card showed.
                AsyncData() => [EmptyNote(l10n.referOff(context.brand.name))],
                AsyncError(:final error) => [
                  LoadFailedCard(
                    failure: error is Failure ? error : const UnexpectedFailure(),
                    onRetry: () => ref.invalidate(referralsProvider),
                  ),
                ],
                _ => const [LoadingNote()],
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
        if (referrals.youGet case final gift?)
          _Gift(
            key: const Key('you-get'),
            title: l10n.referYouGet,
            discount: l10n.promoOff(discountText(gift.discount, languageCode)),
            when: l10n.referYouGetWhen(gift.days),
          ),
        if (referrals.friendGets case final gift?)
          _Gift(
            key: const Key('friend-gets'),
            title: l10n.referFriendGets,
            discount: l10n.promoOff(discountText(gift.discount, languageCode)),
            when: l10n.referFriendGetsWhen(gift.days),
          ),
        const SizedBox(height: 28),
        SectionHeader(l10n.referYourCode),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 12, 12, 12),
          decoration: BoxDecoration(color: AppColors.press, borderRadius: BorderRadius.circular(AppRadii.sheet)),
          child: Row(
            children: [
              Expanded(
                // Read out letter by letter at the desk.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    code,
                    key: const Key('invite-code'),
                    style: textTheme.displaySmall?.copyWith(letterSpacing: 4),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              RoundButton(
                key: const Key('copy-code'),
                icon: VoltIcons.copy,
                tooltip: l10n.referCopyCode,
                background: AppColors.page,
                onPressed: () => _copy(context, code),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(referrals.link == null ? l10n.referHowCode : l10n.referHow, style: textTheme.bodySmall),
        const SizedBox(height: 18),
        PrimaryButton(
          key: const Key('share-link'),
          label: referrals.link == null ? l10n.referShareCode : l10n.referShare,
          icon: VoltIcons.share,
          onPressed: () => unawaited(share()),
        ),
        if (referrals.link case final link?) ...[
          const SizedBox(height: 10),
          PrimaryButton(
            key: const Key('copy-link'),
            label: l10n.referCopyLink,
            icon: VoltIcons.link,
            tone: ButtonTone.quiet,
            onPressed: () => _copy(context, link),
          ),
        ],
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
        DetailRow(key: const Key('friends-invited'), label: l10n.referInvited, value: '${referrals.invited}'),
        DetailRow(key: const Key('friends-joined'), label: l10n.referJoined, value: '${referrals.joined}'),
        if (referrals.youGet != null || referrals.earned > 0)
          DetailRow(key: const Key('codes-earned'), label: l10n.referEarned, value: '${referrals.earned}'),
      ],
    );
  }
}

/// What one side gets, and when.
class _Gift extends StatelessWidget {
  const _Gift({super.key, required this.title, required this.discount, required this.when});

  final String title;
  final String discount;
  final String when;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LineRow(
      child: Row(
        children: [
          const IconCircle(icon: VoltIcons.gift),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.bodySmall),
                Text(discount, style: textTheme.titleMedium),
                Text(when, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
