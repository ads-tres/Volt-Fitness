import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/member_photo.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/files/share_file.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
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
      appBar: AppBar(
        title: Text(profile.value?.name ?? l10n.memberPageTitle),
        actions: [
          if (profile.value case final member? when ref.watch(deskRolesProvider).mayAddMembers)
            IconButton(
              key: const Key('edit-member'),
              tooltip: l10n.editMember,
              onPressed: () => _edit(member),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (profile) {
            AsyncData(:final value) => [
              _Header(profile: value, onChanged: _reload),
              const SizedBox(height: 16),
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
            _ => [
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink)),
              ),
            ],
          },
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
  'active' => CheckInResultView.letInColor,
  'frozen' || 'upcoming' => const Color(0xFF1F5AA6),
  _ => CheckInResultView.turnedAwayColor,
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: l10n.deskMemberPhoto(profile.name),
          excludeSemantics: true,
          child: InkWell(
            key: const Key('member-page-photo'),
            customBorder: const CircleBorder(),
            onTap: () => showMemberPhotoSheet(context, asSearched, onChanged: onChanged),
            child: MemberPhoto(url: profile.photoUrl, size: 96, fallback: InitialsCircle(name: profile.name, size: 96)),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile.name, style: textTheme.headlineSmall),
              InkWell(
                onTap: () => unawaited(launchUrl(Uri(scheme: 'tel', path: profile.phone))),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.phone_rounded, size: 16),
                      const SizedBox(width: 6),
                      Flexible(child: Text(EthiopianPhone.format(profile.phone), style: textTheme.bodyMedium)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  Chip(
                    key: const Key('member-status'),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: _statusColor(profile.status)),
                    label: Text(
                      [
                        _statusName(context, profile.status),
                        ?profile.planName,
                      ].join(' · '),
                      style: textTheme.labelMedium?.copyWith(color: _statusColor(profile.status)),
                    ),
                  ),
                  if (profile.discountGroupName case final group?)
                    Chip(visualDensity: VisualDensity.compact, label: Text(group, style: textTheme.labelMedium)),
                ],
              ),
              if (profile.balanceDue.amountMinor > 0)
                Text(
                  key: const Key('member-owes'),
                  l10n.deskOwes(profile.balanceDue.format(languageCode)),
                  style: textTheme.titleSmall?.copyWith(color: AppColors.danger),
                ),
              Text(
                [
                  if (profile.registeredOn case final day?) l10n.memberSince(dates.date(day)),
                  ?profile.homeBranchName,
                ].join(' · '),
                style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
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
    final style = OutlinedButton.styleFrom(minimumSize: const Size(0, 40));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          key: const Key('member-page-check-in'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: checkingIn ? null : onCheckIn,
          icon: checkingIn
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.login_rounded, size: 18),
          label: Text(l10n.deskCheckIn),
        ),
        if (roles.maySeePayments && profile.balanceDue.amountMinor > 0)
          OutlinedButton.icon(
            key: const Key('member-page-pay'),
            style: style,
            onPressed: () => showTakePaymentSheet(context, member, onPaid: onChanged),
            icon: const Icon(Icons.payments_rounded, size: 18),
            label: Text(l10n.deskTakePayment),
          ),
        if (roles.maySell)
          OutlinedButton.icon(
            key: const Key('member-page-sell'),
            style: style,
            onPressed: () => showSellPlanSheet(context, member, currentPlanName: profile.planName, onSold: onChanged),
            icon: const Icon(Icons.autorenew_rounded, size: 18),
            label: Text(l10n.deskSellPlan),
          ),
        if (roles.maySell && package.starts(DeskFeature.training))
          OutlinedButton.icon(
            key: const Key('member-page-sell-training'),
            style: style,
            onPressed: () => showSellTrainingSheet(context, member, onChanged: onChanged),
            icon: const Icon(Icons.fitness_center_rounded, size: 18),
            label: Text(l10n.deskSellTraining),
          ),
        if (roles.maySell && package.starts(DeskFeature.classes))
          OutlinedButton.icon(
            key: const Key('member-page-sell-pass'),
            style: style,
            onPressed: () => showSellClassPassSheet(context, member, onChanged: onChanged),
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: Text(l10n.deskSellClassPass),
          ),
        if (roles.maySell && package.starts(DeskFeature.shop))
          OutlinedButton.icon(
            key: const Key('member-page-sell-products'),
            style: style,
            onPressed: () => sellProducts(context, member: member, onSold: onChanged),
            icon: const Icon(Icons.shopping_bag_outlined, size: 18),
            label: Text(l10n.shopSell),
          ),
        if (roles.maySell && package.starts(DeskFeature.invoices))
          OutlinedButton.icon(
            key: const Key('member-page-invoice'),
            style: style,
            onPressed: () => showRaiseInvoiceSheet(context, member, onChanged: onChanged),
            icon: const Icon(Icons.request_quote_outlined, size: 18),
            label: Text(l10n.deskRaiseInvoice),
          ),
        if (roles.mayCancel)
          OutlinedButton.icon(
            key: const Key('member-page-data'),
            style: style,
            onPressed: () => _shareMemberData(context, ref, profile),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(l10n.memberData),
          ),
        if (roles.mayFreeze)
          OutlinedButton.icon(
            key: const Key('member-page-membership'),
            style: style,
            onPressed: () => showMembershipSheet(context, member, onChanged: onChanged),
            icon: const Icon(Icons.card_membership_rounded, size: 18),
            label: Text(l10n.deskMembershipAction),
          ),
      ],
    );
  }
}

/// A titled part of the page.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.children});

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ],
        ),
        const SizedBox(height: 8),
        ...children,
      ],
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
      icon: Icons.card_membership_rounded,
      children: switch (history) {
        AsyncData(value: []) => [Text(l10n.memberNoMemberships, style: textTheme.bodyMedium)],
        AsyncData(:final value) => [
          for (final membership in value) ...[
            ListTile(
              key: Key('membership-row-${membership.id}'),
              contentPadding: EdgeInsets.zero,
              // One changed to another plan neither ran out nor was
              // cancelled, whatever its status.
              title: Text(
                '${membership.planName} · ${switch (membership.changedToPlan) {
                  final plan? => l10n.planChangedTo(plan),
                  null => _statusName(context, membership.status),
                }}',
              ),
              subtitle: Text(
                [
                  '${dates.date(membership.startsOn)} – ${dates.date(membership.endsOn)}',
                  if (membership.changedFromPlan case final plan?) l10n.planChangedFrom(plan),
                  if (membership.unusedValue case final unused?) l10n.deskChangeUnusedValue(unused.format(languageCode)),
                  for (final freeze in membership.freezes)
                    l10n.deskFrozenFrom(dates.date(freeze.startsOn), dates.date(freeze.endsOn)),
                  if (membership.parts case final parts?)
                    ?partsInShort(l10n, dates, languageCode, sale: membership.planName, parts: parts),
                ].join('\n'),
              ),
              trailing: switch (membership.balanceDue) {
                final due? when due.amountMinor > 0 => Text(
                  l10n.deskOwes(due.format(languageCode)),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                ),
                _ => null,
              },
            ),
            if (membership.leftToGiveBack case final left? when left.amountMinor > 0)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.deskLeftToGiveBack(left.format(languageCode)),
                      style: textTheme.titleSmall?.copyWith(color: AppColors.danger),
                    ),
                  ),
                  if (mayRefund)
                    TextButton(
                      key: Key('give-back-${membership.id}'),
                      onPressed: () => giveMoneyBack(
                        context,
                        memberName: member.name,
                        membershipId: membership.id,
                        planName: membership.planName,
                        left: left,
                        onDone: onChanged,
                      ),
                      child: Text(l10n.deskGiveBack),
                    ),
                ],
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
    return _Section(title: context.l10n.trainingTitle, icon: Icons.fitness_center_rounded, children: children);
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
    return _Section(title: context.l10n.progressTitle, icon: Icons.monitor_weight_outlined, children: [child]);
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
    return _Section(title: context.l10n.classPassesTitle, icon: Icons.confirmation_number_outlined, children: children);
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
      icon: Icons.request_quote_outlined,
      children: [
        if (invoices.items.isEmpty && !invoices.isLoading && invoices.failure == null)
          Text(l10n.deskInvoiceNone, style: Theme.of(context).textTheme.bodyMedium),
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
      icon: Icons.receipt_long_rounded,
      children: [
        if (payments.items.isEmpty && !payments.isLoading && payments.failure == null)
          Text(l10n.memberNoPayments, style: textTheme.bodyMedium),
        for (final receipt in payments.items)
          ListTile(
            key: Key('receipt-${receipt.receiptNumber}'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              [
                l10n.receiptNumberTitle(receipt.receiptNumber),
                if (receipt.isRefund) l10n.memberRefund,
                if (receipt.voided) l10n.memberVoided,
              ].join(' · '),
            ),
            subtitle: Text(
              [
                dates.date(receipt.paidOn),
                paymentMethodName(l10n, receipt.method),
                ?receipt.paidFor,
                if (receipt.invoiceNumber case final number?) l10n.invoiceTitle(number),
                if (receipt.saleNumber case final number?) l10n.receiptShopSale(number),
              ].join(' · '),
            ),
            trailing: Text(
              '${receipt.isRefund ? '−' : ''}${receipt.amount.format(languageCode)}',
              style: textTheme.titleSmall?.copyWith(decoration: receipt.voided ? TextDecoration.lineThrough : null),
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
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final visits = ref.watch(memberVisitsProvider(memberId));
    final notifier = ref.read(memberVisitsProvider(memberId).notifier);
    return _Section(
      title: l10n.memberVisits,
      icon: Icons.history_rounded,
      children: [
        if (visits.items.isEmpty && !visits.isLoading && visits.failure == null)
          Text(l10n.memberNoVisits, style: textTheme.bodyMedium),
        for (final DeskCheckIn visit in visits.items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              visit.letIn ? Icons.check_circle_rounded : Icons.block_rounded,
              color: visit.letIn ? CheckInResultView.letInColor : CheckInResultView.turnedAwayColor,
            ),
            title: Text(
              '${dates.date(LocalDate.of(visit.checkedInAt.toLocal()))} · ${DateFormat.Hm().format(visit.checkedInAt.toLocal())}',
            ),
            subtitle: Text([?visit.branchName, if (!visit.letIn) deskReason(l10n, visit.reasonCode)].join(' · ')),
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

    Widget row(String key, String label, String value, {Widget? trailing, VoidCallback? onTap}) => ListTile(
      key: Key(key),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      subtitle: Text(value, style: textTheme.bodyLarge),
      trailing: trailing,
      onTap: onTap,
    );

    return _Section(
      title: l10n.referTitle,
      icon: Icons.card_giftcard_rounded,
      children: [
        Text(l10n.deskReferHelp, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        row(
          'invite-code',
          l10n.deskInviteCode,
          code,
          trailing: IconButton(
            key: const Key('copy-invite-code'),
            tooltip: l10n.referCopyCode,
            onPressed: () {
              unawaited(Clipboard.setData(ClipboardData(text: code)));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.referCopied)));
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
          ),
        ),
        if (member.sentBy case final sentBy?)
          row(
            'member-sent-by',
            l10n.leadSentBy,
            [sentBy.name, if (sentBy.on case final day?) dates.date(day)].join(' · '),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(StaffRoutes.member(sentBy.id)),
          )
        else
          row('member-sent-by', l10n.leadSentBy, l10n.deskSentByNobody),
        row('friends-sent', l10n.deskFriendsSent, l10n.deskFriendsCounts(friends.sent, friends.joined)),
        row('codes-earned', l10n.referEarned, '${friends.rewarded}'),
        if (member.sentBy == null && isNew && ref.watch(deskRolesProvider).mayAddMembers)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('set-sender'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => _setSender(context),
              icon: const Icon(Icons.card_giftcard_rounded, size: 18),
              label: Text(l10n.deskSetSender),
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
    Widget row(String label, String value, {VoidCallback? onTap}) => ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge),
      trailing: onTap == null ? null : const Icon(Icons.phone_rounded, size: 18),
      onTap: onTap,
    );
    return _Section(
      title: l10n.memberDetails,
      icon: Icons.badge_outlined,
      children: [
        if (profile.gender case final gender?)
          row(l10n.memberGender, gender == 'female' ? l10n.newMemberFemale : l10n.newMemberMale),
        if (profile.dateOfBirth case final day?) row(l10n.newMemberBirthday, dates.date(day)),
        if (profile.email case final email?) row(l10n.newMemberEmail, email),
        if ((profile.emergencyContactName, profile.emergencyContactPhone) case (final name?, final phone?))
          row(
            l10n.newMemberEmergency,
            '$name · ${EthiopianPhone.format(phone)}',
            onTap: () => unawaited(launchUrl(Uri(scheme: 'tel', path: phone))),
          ),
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
    final bytes = await ref.read(apiClientProvider).getBytes(deskPath(ref.read(deskSessionProvider), '/members/${profile.id}/data'));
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
