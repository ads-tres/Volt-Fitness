import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/member_photo.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/files/share_file.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../../class_passes/data/desk_class_passes_repository.dart';
import '../../class_passes/presentation/class_pass_sheet.dart';
import '../../class_passes/presentation/sell_class_pass_sheet.dart';
import '../../desk/data/member_search.dart';
import '../../desk/data/new_member_repository.dart';
import '../../desk/presentation/member_photo_sheet.dart';
import '../../desk/presentation/new_member_sheet.dart';
import '../../invoices/data/desk_invoices_repository.dart';
import '../../invoices/domain/desk_invoice.dart';
import '../../invoices/presentation/invoice_sheet.dart';
import '../../invoices/presentation/invoice_tile.dart';
import '../../invoices/presentation/raise_invoice_sheet.dart';
import '../../memberships/data/desk_memberships_repository.dart';
import '../../memberships/presentation/give_back_sheet.dart';
import '../../memberships/presentation/membership_sheet.dart';
import '../../payments/presentation/agree_parts_sheet.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../../plans/presentation/sell_plan_sheet.dart';
import '../../progress/data/desk_progress_repository.dart';
import '../../progress/presentation/member_progress_tile.dart';
import '../../referrals/data/desk_referrals_repository.dart';
import '../../referrals/presentation/set_sender_sheet.dart';
import '../../scan/data/check_in_repository.dart';
import '../../scan/data/scan_outbox.dart';
import '../../scan/domain/desk_check_in.dart';
import '../../scan/presentation/check_in_result.dart';
import '../../scan/presentation/scan_page.dart';
import '../../shop/presentation/sell_products_sheet.dart';
import '../../training/data/desk_training_repository.dart';
import '../../training/presentation/member_training_tile.dart';
import '../../training/presentation/sell_training_sheet.dart';
import '../data/member_profile_repository.dart';

/// Every membership of the member, ended and cancelled too.
final memberHistoryProvider = FutureProvider.autoDispose.family<List<DeskMembership>, int>(
  (ref, memberId) => ref.read(deskMembershipsRepositoryProvider).history(memberId),
);

/// All of the member's invoices.
InvoiceQuery _invoicesOf(int memberId) => (memberId: memberId, filter: InvoiceFilter.all);

/// One member in full: who they are, what they can do at the desk, and
/// their memberships, training, progress, class passes, invoices, payments and
/// visits. Each part loads on its own, so one failing doesn't hide the others.
class MemberPage extends ConsumerStatefulWidget {
  const MemberPage({super.key, required this.memberId});

  final int memberId;

  @override
  ConsumerState<MemberPage> createState() => _MemberPageState();
}

class _MemberPageState extends ConsumerState<MemberPage> {
  var _checkingIn = false;

  int get _id => widget.memberId;

  /// After an action: everything on the page loads again.
  void _reload() {
    ref
      ..invalidate(memberProfileProvider(_id))
      ..invalidate(memberHistoryProvider(_id))
      ..invalidate(memberTrainingProvider(_id))
      ..invalidate(memberProgressProvider(_id))
      ..invalidate(memberClassPassesProvider(_id))
      ..invalidate(deskInvoicesProvider(_invoicesOf(_id)))
      ..invalidate(memberPaymentsProvider(_id))
      ..invalidate(memberVisitsProvider(_id));
  }

  Future<void> _edit(DeskMemberProfile member) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await showNewMemberSheet(context, editing: member);
    if (!mounted || outcome == null) return;
    if (outcome.findPhone case final phone?) {
      // Their number belongs to someone else: look them up in Desk search.
      messenger.showSnackBar(SnackBar(content: Text(l10n.editMemberPhoneTaken(EthiopianPhone.format(phone)))));
      return;
    }
    if (outcome.saved) {
      _reload();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.editMemberSaved)));
    }
  }

  Future<void> _checkIn() async {
    setState(() => _checkingIn = true);
    try {
      final checkIn = await ref.read(checkInRepositoryProvider).atDesk(_id);
      unawaited(ref.read(scanOutboxProvider.notifier).flush());
      if (!mounted) return;
      setState(() => _checkingIn = false);
      final navigator = Navigator.of(context);
      final hide = Timer(ScanPage.resultShownFor, () {
        if (navigator.canPop()) navigator.pop();
      });
      await showGeneralDialog<void>(
        context: context,
        pageBuilder: (context, _, _) => CheckInResultView(checkIn: checkIn, onDone: () => Navigator.of(context).pop()),
      );
      hide.cancel();
      _reload();
    } on Failure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(context.l10n, failure))));
      }
    } finally {
      if (mounted) setState(() => _checkingIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = ref.watch(memberProfileProvider(_id));
    final package = ref.watch(deskPackageProvider);
    return Scaffold(
      appBar: PageBar(
        title: profile.value?.name ?? l10n.memberPageTitle,
        actions: [
          if (profile.value case final member? when ref.watch(deskRolesProvider).mayAddMembers)
            RoundButton(
              key: const Key('edit-member'),
              icon: VoltIcons.edit,
              tooltip: l10n.editMember,
              onPressed: () => _edit(member),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        // Not a list: its parts would load again on the way back up, and the
        // page would jump.
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: switch (profile) {
              AsyncData(:final value) => [
                _Header(profile: value, onChanged: _reload),
                const SizedBox(height: 18),
                _Actions(profile: value, checkingIn: _checkingIn, onCheckIn: _checkIn, onChanged: _reload),
                _Memberships(member: value, onChanged: _reload),
                if (package.shows(DeskFeature.training)) _Training(memberId: _id, onChanged: _reload),
                if (ref.watch(deskRolesProvider).mayTrackProgress && package.shows(DeskFeature.progress))
                  _Progress(memberId: _id),
                if (ref.watch(deskRolesProvider).maySeePayments) ...[
                  if (package.shows(DeskFeature.classes)) _ClassPasses(memberId: _id, onChanged: _reload),
                  if (package.shows(DeskFeature.invoices)) _Invoices(memberId: _id, onChanged: _reload),
                  _Payments(memberId: _id),
                ],
                _Visits(memberId: _id),
                _ReferAFriend(member: value, onChanged: _reload),
                _Details(profile: value),
              ],
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(memberProfileProvider(_id)),
                ),
              ],
              _ => const [LoadingNote()],
            },
          ),
        ),
      ),
    );
  }
}

String _statusName(BuildContext context, String? status) {
  final l10n = context.l10n;
  return switch (status) {
    'active' => l10n.deskStatusActive,
    'frozen' => l10n.deskStatusFrozen,
    'upcoming' => l10n.deskStatusUpcoming,
    'expired' => l10n.memberStatusEnded,
    'cancelled' => l10n.memberStatusCancelled,
    _ => l10n.memberStatusNoPlan,
  };
}

Color _statusColor(String? status) => switch (status) {
  'active' => AppColors.success,
  'frozen' || 'upcoming' => AppColors.ink,
  _ => AppColors.attention,
};

class _Header extends ConsumerWidget {
  const _Header({required this.profile, required this.onChanged});

  final DeskMemberProfile profile;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final asSearched = DeskMember(id: profile.id, name: profile.name, phone: profile.phone, photoUrl: profile.photoUrl);
    final today = ref.watch(todayProvider);
    // The plan going on, for the marks around their photo.
    final plan = ref
        .watch(memberHistoryProvider(profile.id))
        .value
        ?.where((plan) => plan.status == profile.status && plan.endsOn == profile.endsOn)
        .firstOrNull;
    final runs = plan != null && (profile.status == 'active' || profile.status == 'frozen');
    final isActive = profile.status == 'active';
    return Row(
      children: [
        Semantics(
          button: true,
          label: l10n.deskMemberPhoto(profile.name),
          excludeSemantics: true,
          child: InkWell(
            key: const Key('member-page-photo'),
            customBorder: const CircleBorder(),
            onTap: () => showMemberPhotoSheet(context, asSearched, onChanged: onChanged),
            child: Dial(
              size: 92,
              total: runs ? plan.startsOn.daysUntil(plan.endsOn) + 1 : Dial.most,
              left: runs ? today.daysUntil(plan.endsOn) + 1 : 0,
              color: isActive ? null : AppColors.markPaused,
              child: MemberPhoto(
                url: profile.photoUrl,
                size: 62,
                fallback: Initials(name: profile.name, size: 62),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              StatusText(
                key: const Key('member-status'),
                _statusName(context, profile.status),
                icon: isActive ? VoltIcons.check : null,
                color: _statusColor(profile.status),
              ),
              if (profile.planName case final name?)
                Text(switch (profile.endsOn) {
                  final day? => l10n.memberUntil(name, dates.dayMonth(day)),
                  null => name,
                }, style: textTheme.titleSmall),
              InkWell(
                onTap: () => unawaited(launchUrl(Uri(scheme: 'tel', path: profile.phone))),
                child: Text(EthiopianPhone.format(profile.phone), style: textTheme.bodySmall),
              ),
              if (profile.balanceDue.amountMinor > 0)
                StatusText.attention(
                  key: const Key('member-owes'),
                  l10n.deskOwes(profile.balanceDue.format(languageCode)),
                ),
              if (profile.discountGroupName case final group?) Text(group, style: textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 12),
        RoundButton(
          icon: VoltIcons.call,
          tooltip: l10n.numbersCall(EthiopianPhone.format(profile.phone)),
          onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: profile.phone))),
        ),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.profile, required this.checkingIn, required this.onCheckIn, required this.onChanged});

  final DeskMemberProfile profile;
  final bool checkingIn;
  final VoidCallback onCheckIn;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final roles = ref.watch(deskRolesProvider);
    final package = ref.watch(deskPackageProvider);
    final member = (id: profile.id, name: profile.name, phone: profile.phone);
    final actions = [
      if (roles.maySeePayments && profile.balanceDue.amountMinor > 0)
        CircleAction(
          key: const Key('member-page-pay'),
          icon: VoltIcons.cash,
          label: l10n.deskTakePayment,
          size: 50,
          onTap: () => showTakePaymentSheet(context, member, onPaid: onChanged),
        ),
      if (roles.maySell)
        CircleAction(
          key: const Key('member-page-sell'),
          icon: VoltIcons.renew,
          label: l10n.deskSellPlan,
          size: 50,
          onTap: () => showSellPlanSheet(context, member, currentPlanName: profile.planName, onSold: onChanged),
        ),
      if (roles.maySell && package.starts(DeskFeature.training))
        CircleAction(
          key: const Key('member-page-sell-training'),
          icon: VoltIcons.dumbbell,
          label: l10n.deskSellTraining,
          size: 50,
          onTap: () => showSellTrainingSheet(context, member, onChanged: onChanged),
        ),
      if (roles.maySell && package.starts(DeskFeature.classes))
        CircleAction(
          key: const Key('member-page-sell-pass'),
          icon: VoltIcons.ticket,
          label: l10n.deskSellClassPass,
          size: 50,
          onTap: () => showSellClassPassSheet(context, member, onChanged: onChanged),
        ),
      if (roles.maySell && package.starts(DeskFeature.shop))
        CircleAction(
          key: const Key('member-page-sell-products'),
          icon: VoltIcons.bag,
          label: l10n.shopSell,
          size: 50,
          onTap: () => sellProducts(context, member: member, onSold: onChanged),
        ),
      if (roles.maySell && package.starts(DeskFeature.invoices))
        CircleAction(
          key: const Key('member-page-invoice'),
          icon: VoltIcons.receipt,
          label: l10n.deskRaiseInvoice,
          size: 50,
          onTap: () => showRaiseInvoiceSheet(context, member, onChanged: onChanged),
        ),
      if (roles.mayCancel)
        CircleAction(
          key: const Key('member-page-data'),
          icon: VoltIcons.download,
          label: l10n.memberData,
          size: 50,
          onTap: () => _shareMemberData(context, ref, profile),
        ),
      if (roles.mayFreeze)
        CircleAction(
          key: const Key('member-page-membership'),
          icon: VoltIcons.card,
          label: l10n.deskMembershipAction,
          size: 50,
          onTap: () => showMembershipSheet(context, member, onChanged: onChanged),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          key: const Key('member-page-check-in'),
          label: l10n.deskCheckIn,
          isLoading: checkingIn,
          onPressed: checkingIn ? null : onCheckIn,
        ),
        const SizedBox(height: 14),
        // Four to a row.
        for (var row = 0; row < actions.length; row += 4)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var each = row; each < row + 4; each++)
                Expanded(child: each < actions.length ? actions[each] : const SizedBox.shrink()),
            ],
          ),
      ],
    );
  }
}

/// A titled part of the page.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.section),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [SectionHeader(title, space: 4), ...children],
    ),
  );
}

class _Memberships extends ConsumerWidget {
  const _Memberships({required this.member, required this.onChanged});

  final DeskMemberProfile member;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final memberId = member.id;
    final mayRefund = ref.watch(deskRolesProvider).mayRefund;
    final history = ref.watch(memberHistoryProvider(memberId));
    return _Section(
      title: l10n.memberMemberships,
      children: switch (history) {
        AsyncData(value: []) => [EmptyNote.inSection(l10n.memberNoMemberships)],
        AsyncData(:final value) => [
          for (final membership in value) ...[
            LineRow(
              key: Key('membership-row-${membership.id}'),
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: EndRow(
                start: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(membership.planName, style: textTheme.titleSmall),
                    for (final line in [
                      '${dates.date(membership.startsOn)} – ${dates.date(membership.endsOn)}',
                      if (membership.changedFromPlan case final plan?) l10n.planChangedFrom(plan),
                      if (membership.unusedValue case final unused?)
                        l10n.deskChangeUnusedValue(unused.format(languageCode)),
                      for (final freeze in membership.freezes)
                        l10n.deskFrozenFrom(dates.date(freeze.startsOn), dates.date(freeze.endsOn)),
                      if (membership.parts case final parts?)
                        ?partsInShort(l10n, dates, languageCode, sale: membership.planName, parts: parts),
                    ])
                      Text(line, style: textTheme.bodySmall),
                  ],
                ),
                end: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // One changed to another plan neither ran out nor was
                    // cancelled, whatever its status.
                    StatusText(
                      switch (membership.changedToPlan) {
                        final plan? => l10n.planChangedTo(plan),
                        null => _statusName(context, membership.status),
                      },
                      textAlign: TextAlign.end,
                      color: membership.changedToPlan == null && membership.status == 'active'
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    if (membership.balanceDue case final due? when due.amountMinor > 0)
                      StatusText.attention(l10n.deskOwes(due.format(languageCode)), textAlign: TextAlign.end),
                  ],
                ),
              ),
            ),
            if (membership.leftToGiveBack case final left? when left.amountMinor > 0)
              LineRow(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.deskLeftToGiveBack(left.format(languageCode)),
                        style: textTheme.titleSmall?.copyWith(color: AppColors.attention),
                      ),
                    ),
                    if (mayRefund) ...[
                      const SizedBox(width: 12),
                      PrimaryButton(
                        key: Key('give-back-${membership.id}'),
                        label: l10n.deskGiveBack,
                        tone: ButtonTone.quiet,
                        compact: true,
                        onPressed: () => giveMoneyBack(
                          context,
                          memberName: member.name,
                          membershipId: membership.id,
                          planName: membership.planName,
                          left: left,
                          onDone: onChanged,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ],
        AsyncError(:final error) => [
          LoadFailedCard(
            failure: error is Failure ? error : const UnexpectedFailure(),
            onRetry: () => ref.invalidate(memberHistoryProvider(memberId)),
          ),
        ],
        _ => const [listLoading],
      },
    );
  }
}

/// The member's personal training, for trainers only what is with them;
/// nothing for the many who never bought any.
class _Training extends ConsumerWidget {
  const _Training({required this.memberId, required this.onChanged});

  final int memberId;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final training = ref.watch(memberTrainingProvider(memberId));
    final children = switch (training) {
      AsyncData(:final value) => [
        for (final each in value)
          MemberTrainingTile(
            key: Key('training-${each.id}'),
            training: each,
            // It may be paid, cancelled or booked on there.
            onTap: () => unawaited(
              context.push(StaffRoutes.memberTraining(each.id)).then((_) {
                if (context.mounted) onChanged();
              }),
            ),
          ),
      ],
      AsyncError(:final error) => [
        LoadFailedCard(
          failure: error is Failure ? error : const UnexpectedFailure(),
          onRetry: () => ref.invalidate(memberTrainingProvider(memberId)),
        ),
      ],
      _ => const <Widget>[],
    };
    if (children.isEmpty) return const SizedBox.shrink();
    return _Section(title: context.l10n.trainingTitle, children: children);
  }
}

/// The member's measurements and goals; nothing when they aren't this staff
/// member's to see: a trainer who doesn't train them, or a manager of
/// another branch.
class _Progress extends ConsumerWidget {
  const _Progress({required this.memberId});

  final int memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = switch (ref.watch(memberProgressProvider(memberId))) {
      AsyncData(:final value) => MemberProgressTile(
        key: const Key('member-progress'),
        memberId: memberId,
        overview: value,
      ),
      AsyncError(error: ForbiddenFailure()) => null,
      AsyncError(:final error) => LoadFailedCard(
        failure: error is Failure ? error : const UnexpectedFailure(),
        onRetry: () => ref.invalidate(memberProgressProvider(memberId)),
      ),
      _ => null,
    };
    if (child == null) return const SizedBox.shrink();
    return _Section(title: context.l10n.progressTitle, children: [child]);
  }
}

/// The member's class passes; nothing for the many who never bought one.
class _ClassPasses extends ConsumerWidget {
  const _ClassPasses({required this.memberId, required this.onChanged});

  final int memberId;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passes = ref.watch(memberClassPassesProvider(memberId));
    final children = switch (passes) {
      AsyncData(:final value) => [
        for (final pass in value)
          DeskClassPassTile(
            key: Key('class-pass-${pass.id}'),
            pass: pass,
            onTap: () => showDeskClassPassSheet(context, pass, onChanged: onChanged),
          ),
      ],
      AsyncError(:final error) => [
        LoadFailedCard(
          failure: error is Failure ? error : const UnexpectedFailure(),
          onRetry: () => ref.invalidate(memberClassPassesProvider(memberId)),
        ),
      ],
      _ => const <Widget>[],
    };
    if (children.isEmpty) return const SizedBox.shrink();
    return _Section(title: context.l10n.classPassesTitle, children: children);
  }
}

class _Invoices extends ConsumerWidget {
  const _Invoices({required this.memberId, required this.onChanged});

  final int memberId;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final invoices = ref.watch(deskInvoicesProvider(_invoicesOf(memberId)));
    final notifier = ref.read(deskInvoicesProvider(_invoicesOf(memberId)).notifier);
    return _Section(
      title: l10n.invoicesTitle,
      children: [
        if (invoices.items.isEmpty && !invoices.isLoading && invoices.failure == null)
          EmptyNote.inSection(l10n.deskInvoiceNone),
        for (final invoice in invoices.items)
          DeskInvoiceTile(
            key: Key('invoice-${invoice.id}'),
            invoice: invoice,
            onTap: () => showDeskInvoiceSheet(context, invoice, onChanged: onChanged),
          ),
        ...pagedFooter(context, invoices, notifier.loadMore, notifier.refresh),
      ],
    );
  }
}

class _Payments extends ConsumerWidget {
  const _Payments({required this.memberId});

  final int memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final payments = ref.watch(memberPaymentsProvider(memberId));
    final notifier = ref.read(memberPaymentsProvider(memberId).notifier);
    return _Section(
      title: l10n.memberPayments,
      children: [
        if (payments.items.isEmpty && !payments.isLoading && payments.failure == null)
          EmptyNote.inSection(l10n.memberNoPayments),
        for (final receipt in payments.items)
          LineRow(
            key: Key('receipt-${receipt.receiptNumber}'),
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: EndRow(
              start: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(receipt.paidFor ?? paymentMethodName(l10n, receipt.method), style: textTheme.titleSmall),
                  Text(
                    [
                      if (receipt.paidFor != null) paymentMethodName(l10n, receipt.method),
                      dates.date(receipt.paidOn),
                      l10n.receiptNumberTitle(receipt.receiptNumber),
                      if (receipt.invoiceNumber case final number?) l10n.invoiceTitle(number),
                      if (receipt.saleNumber case final number?) l10n.receiptShopSale(number),
                    ].join(' · '),
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
              end: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${receipt.isRefund ? '−' : ''}${receipt.amount.format(languageCode)}',
                    textAlign: TextAlign.end,
                    style: textTheme.titleSmall?.copyWith(
                      decoration: receipt.voided ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (receipt.isRefund || receipt.voided)
                    StatusText(
                      [if (receipt.isRefund) l10n.memberRefund, if (receipt.voided) l10n.memberVoided].join(' · '),
                      textAlign: TextAlign.end,
                    ),
                ],
              ),
            ),
          ),
        ...pagedFooter(context, payments, notifier.loadMore, notifier.refresh),
      ],
    );
  }
}

class _Visits extends ConsumerWidget {
  const _Visits({required this.memberId});

  final int memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final visits = ref.watch(memberVisitsProvider(memberId));
    final notifier = ref.read(memberVisitsProvider(memberId).notifier);
    return _Section(
      title: l10n.memberVisits,
      children: [
        if (visits.items.isEmpty && !visits.isLoading && visits.failure == null)
          EmptyNote.inSection(l10n.memberNoVisits),
        for (final DeskCheckIn visit in visits.items)
          TileLine(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                visit.letIn ? VoltIcons.checkCircle : VoltIcons.block,
                color: visit.letIn ? AppColors.success : AppColors.attention,
              ),
              title: Text(
                '${dates.date(LocalDate.of(visit.checkedInAt.toLocal()))} · ${DateFormat.Hm().format(visit.checkedInAt.toLocal())}',
              ),
              subtitle: Text([?visit.branchName, if (!visit.letIn) deskReason(l10n, visit.reasonCode)].join(' · ')),
            ),
          ),
        ...pagedFooter(context, visits, notifier.loadMore, notifier.refresh),
      ],
    );
  }
}

/// Refer a friend (the API's ADR 0076): the member's invite code, who sent
/// them, and the friends they sent. Shown while the gym gives something for
/// it, or once there is something to show.
class _ReferAFriend extends ConsumerWidget {
  const _ReferAFriend({required this.member, required this.onChanged});

  final DeskMemberProfile member;
  final VoidCallback onChanged;

  Future<void> _setSender(BuildContext context) async {
    final name = await showSetSenderSheet(context, member);
    if (name == null || !context.mounted) return;
    onChanged();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.deskSenderSet(name, member.name))));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = member.inviteCode;
    final friends = member.friends;
    final shown = member.sentBy != null || friends.sent > 0 || (ref.watch(referAFriendOnProvider).value ?? false);
    if (code == null || !shown) return const SizedBox.shrink();
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    // Only until their first plan; the API refuses it afterwards.
    final isNew = ref.watch(memberHistoryProvider(member.id)).value?.every((plan) => !plan.isRealPlan) ?? false;

    Widget row(String key, String label, String value) => DetailRow(key: Key(key), label: label, value: value);

    return _Section(
      title: l10n.referTitle,
      children: [
        Text(l10n.deskReferHelp, style: textTheme.bodySmall),
        const SizedBox(height: 10),
        DetailRow(
          key: const Key('invite-code'),
          label: l10n.deskInviteCode,
          value: code,
          action: RoundButton(
            key: const Key('copy-invite-code'),
            icon: VoltIcons.copy,
            tooltip: l10n.referCopyCode,
            onPressed: () {
              unawaited(Clipboard.setData(ClipboardData(text: code)));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.referCopied)));
            },
          ),
        ),
        if (member.sentBy case final sentBy?)
          OpenRow(
            key: const Key('member-sent-by'),
            title: sentBy.name,
            subtitle: [l10n.leadSentBy, if (sentBy.on case final day?) dates.date(day)].join(' · '),
            onTap: () => context.push(StaffRoutes.member(sentBy.id)),
          )
        else
          row('member-sent-by', l10n.leadSentBy, l10n.deskSentByNobody),
        row('friends-sent', l10n.deskFriendsSent, l10n.deskFriendsCounts(friends.sent, friends.joined)),
        row('codes-earned', l10n.referEarned, '${friends.rewarded}'),
        if (member.sentBy == null && isNew && ref.watch(deskRolesProvider).mayAddMembers)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: PrimaryButton(
              key: const Key('set-sender'),
              label: l10n.deskSetSender,
              icon: VoltIcons.gift,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: () => _setSender(context),
            ),
          ),
      ],
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.profile});

  final DeskMemberProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    Widget row(String label, String value) => DetailRow(label: label, value: value);
    return _Section(
      title: l10n.memberDetails,
      children: [
        if (profile.gender case final gender?)
          row(l10n.memberGender, gender == 'female' ? l10n.newMemberFemale : l10n.newMemberMale),
        if (profile.dateOfBirth case final day?) row(l10n.newMemberBirthday, dates.date(day)),
        if (profile.email case final email?) row(l10n.newMemberEmail, email),
        if ((profile.emergencyContactName, profile.emergencyContactPhone) case (final name?, final phone?))
          DetailRow(
            label: l10n.newMemberEmergency,
            note: '$name · ${EthiopianPhone.format(phone)}',
            value: '',
            action: RoundButton(
              icon: VoltIcons.call,
              tooltip: l10n.numbersCall(EthiopianPhone.format(phone)),
              onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: phone))),
            ),
          ),
        if (profile.registeredOn case final day?) row(l10n.memberJoined, dates.date(day)),
        if (profile.homeBranchName case final branch?) row(l10n.memberHomeBranch, branch),
        row(l10n.memberLanguage, profile.messageLanguage == 'am' ? 'አማርኛ' : 'English'),
      ],
    );
  }
}

/// Everything the gym holds about the member, as a ZIP to hand them (`GET
/// members/{id}/data`, the API's ADR 0049), for owners and managers.
Future<void> _shareMemberData(BuildContext context, WidgetRef ref, DeskMemberProfile profile) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.memberDataPreparing)));
  try {
    final bytes = await ref
        .read(apiClientProvider)
        .getBytes(deskPath(ref.read(deskSessionProvider), '/members/${profile.id}/data'));
    await ref.read(fileSharerProvider).share(bytes, name: 'member-${profile.id}-data.zip', mimeType: 'application/zip');
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.memberDataReady(profile.name))));
  } on Failure catch (failure) {
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message ?? failureMessage(l10n, failure))));
  }
}
