import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/member_photo.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../../l10n/app_localizations.dart';
import '../domain/desk_check_in.dart';

/// The reason shown when the desk has no internet and no door list good
/// now, so it can't decide.
const noDoorList = 'NO_DOOR_LIST';

/// Amber, for scans waiting for the internet.
const offlineColor = AppColors.attention;

/// The answer at the door, big enough to read from the desk: green, with who
/// it is, when let in; ink, with why, when turned away. What the member owes,
/// and is late with, shows either way, for the desk to ask for. Tapping it,
/// or waiting, goes back to scanning.
class CheckInResultView extends ConsumerWidget {
  const CheckInResultView({
    super.key,
    required this.checkIn,
    required this.onDone,
    this.onTakePayment,
    this.onRenew,
    this.onEndFreeze,
    this.onOpenMember,
  });

  /// The reasons a new plan would let the member in.
  static const renewable = {'MEMBERSHIP_EXPIRED', 'MEMBERSHIP_NONE', 'VISITS_USED_UP'};

  static const letInColor = AppColors.success;
  static const turnedAwayColor = AppColors.ink;

  final DeskCheckIn checkIn;
  final VoidCallback onDone;

  /// Opens the payment sheet for what the member owes; only online, when
  /// the API named the member.
  final VoidCallback? onTakePayment;

  /// Opens the sheet to sell a plan, for a member turned away for having
  /// none that lets them in; only online, when the API named the member.
  final VoidCallback? onRenew;

  /// Opens the member's memberships to end the freeze that turned them away;
  /// only online, when the API named the member.
  final VoidCallback? onEndFreeze;

  /// Opens the member's page; only online, when the API named the member.
  final VoidCallback? onOpenMember;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    final dates = ref.watch(dateTextProvider);
    final color = checkIn.letIn ? letInColor : turnedAwayColor;
    // Online, and the API said who it is.
    final known = !checkIn.offline && checkIn.memberId != null;
    final plan = switch ((checkIn.planName, checkIn.endsOn)) {
      (final plan?, final endsOn?) => l10n.deskPlanUntil(plan, dates.date(endsOn)),
      (final plan?, null) => plan,
      _ => null,
    };
    final (Key, String, VoidCallback)? answer = !known || checkIn.letIn
        ? null
        : switch (checkIn.reasonCode) {
            final reason when onRenew != null && renewable.contains(reason) => (
              const Key('result-renew'),
              l10n.deskRenew,
              onRenew!,
            ),
            'MEMBERSHIP_FROZEN' when onEndFreeze != null => (
              const Key('result-end-freeze'),
              l10n.deskEndFreezeAction,
              onEndFreeze!,
            ),
            _ => null,
          };

    return Semantics(
      liveRegion: true,
      child: GestureDetector(
        key: const Key('check-in-result'),
        behavior: HitTestBehavior.opaque,
        onTap: onDone,
        child: Material(
          color: color,
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                    child: Column(
                      children: [
                        _Face(checkIn: checkIn, background: color),
                        const SizedBox(height: 26),
                        FittedBox(
                          child: Text(
                            checkIn.letIn ? l10n.deskLetIn : l10n.deskTurnedAway,
                            style: textTheme.displayMedium?.copyWith(fontSize: 44, height: 50 / 44),
                          ),
                        ),
                        if (!checkIn.letIn) ...[
                          const SizedBox(height: 6),
                          Text(
                            deskReason(l10n, checkIn.reasonCode),
                            textAlign: TextAlign.center,
                            style: textTheme.titleLarge?.copyWith(color: AppColors.attentionOnInk),
                          ),
                        ],
                        if (checkIn.offline) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(VoltIcons.offline, color: Colors.white, size: 18),
                              const SizedBox(width: 6),
                              Flexible(child: Text(l10n.deskDecidedOffline, style: textTheme.labelLarge)),
                            ],
                          ),
                        ],
                        if (checkIn.memberName case final name?) ...[
                          const SizedBox(height: 22),
                          Text(name, textAlign: TextAlign.center, style: textTheme.headlineSmall),
                          if (checkIn.memberPhone case final phone?) ...[
                            const SizedBox(height: 4),
                            Text(EthiopianPhone.format(phone), style: textTheme.bodyLarge),
                          ],
                        ],
                        if (plan != null) Text(plan, textAlign: TextAlign.center, style: textTheme.bodyLarge),
                        if (checkIn.hasToPay) ...[
                          const SizedBox(height: 24),
                          _ToPay(checkIn: checkIn, onTakePayment: known ? onTakePayment : null),
                        ],
                        if (answer != null || (known && onOpenMember != null)) ...[
                          SizedBox(height: checkIn.hasToPay ? 10 : 24),
                          Row(
                            children: [
                              if (answer case (final key, final label, final onPressed)?) ...[
                                Expanded(
                                  child: _ResultButton(
                                    key: key,
                                    label: label,
                                    onPressed: onPressed,
                                    background: Colors.white,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              if (onOpenMember case final open?)
                                Expanded(
                                  child: _ResultButton(
                                    key: const Key('result-open-member'),
                                    label: l10n.memberOpenPage,
                                    onPressed: open,
                                    background: Colors.white.withValues(alpha: 0.16),
                                    color: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const Spacer(),
                        const SizedBox(height: 20),
                        Text(l10n.deskTapToContinue, textAlign: TextAlign.center, style: textTheme.titleSmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The member's photo, large, so the desk sees the person is the member, or
/// just the answer, inside a full dial or an empty one.
class _Face extends StatelessWidget {
  const _Face({required this.checkIn, required this.background});

  final DeskCheckIn checkIn;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final icon = checkIn.letIn ? VoltIcons.check : VoltIcons.close;
    final photo = checkIn.memberPhotoUrl;
    return Dial(
      size: 212,
      total: Dial.most,
      left: checkIn.letIn ? Dial.most : 0,
      color: Colors.white,
      offColor: Colors.white.withValues(alpha: 0.28),
      mark: const Size(6, 19),
      child: photo == null
          ? Container(
              width: 128,
              height: 128,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(icon, size: 64, color: background),
            )
          : Stack(
              children: [
                MemberPhoto(
                  url: photo,
                  size: 148,
                  fallback: Initials(name: checkIn.memberName ?? '', size: 148),
                ),
                PositionedDirectional(
                  end: 4,
                  bottom: 4,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: background, width: 4),
                    ),
                    child: Icon(icon, size: 22, color: background),
                  ),
                ),
              ],
            ),
    );
  }
}

/// What the member owes and is late with, on white, with the way to take it.
class _ToPay extends ConsumerWidget {
  const _ToPay({required this.checkIn, required this.onTakePayment});

  final DeskCheckIn checkIn;
  final VoidCallback? onTakePayment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.page, borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (checkIn.owes)
                    Text(l10n.deskOwes(checkIn.balanceDue!.format(languageCode)), style: textTheme.titleMedium),
                  for (final late in checkIn.late)
                    Text(
                      l10n.deskLateWith(late.amount.format(languageCode), late.saleName, dates.date(late.dueOn)),
                      style: textTheme.labelLarge?.copyWith(color: AppColors.attention),
                    ),
                ],
              ),
            ),
            if (onTakePayment case final takePayment?) ...[
              const SizedBox(width: 12),
              PrimaryButton(
                key: const Key('result-take-payment'),
                label: l10n.deskTakePayment,
                tone: ButtonTone.second,
                compact: true,
                onPressed: takePayment,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultButton extends StatelessWidget {
  const _ResultButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.background,
    required this.color,
  });

  final String label;
  final VoidCallback onPressed;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(backgroundColor: background, foregroundColor: color),
    onPressed: onPressed,
    child: Text(label, textAlign: TextAlign.center),
  );
}

/// Why the door turned a member away, for the desk, by the API's reason
/// code (the members-app contract lists them).
String deskReason(AppLocalizations l10n, String? reasonCode) => switch (reasonCode) {
  'CREDENTIAL_INVALID' => l10n.deskReasonCredentialInvalid,
  'CREDENTIAL_REVOKED' => l10n.deskReasonCredentialRevoked,
  'CODE_EXPIRED' => l10n.deskReasonCodeExpired,
  'CODE_ALREADY_USED' => l10n.deskReasonCodeAlreadyUsed,
  'OUTSIDE_HOURS' => l10n.deskReasonOutsideHours,
  noDoorList => l10n.deskReasonNoDoorList,
  'MEMBERSHIP_NONE' => l10n.deskReasonMembershipNone,
  'MEMBERSHIP_EXPIRED' => l10n.deskReasonMembershipExpired,
  'MEMBERSHIP_FROZEN' => l10n.deskReasonMembershipFrozen,
  'BRANCH_NOT_ALLOWED' => l10n.deskReasonBranchNotAllowed,
  'VISITS_USED_UP' => l10n.deskReasonVisitsUsedUp,
  'ALREADY_CHECKED_IN' => l10n.deskReasonAlreadyCheckedIn,
  _ => l10n.deskReasonOther,
};
