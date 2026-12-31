import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/env.dart';
import '../../../../core/design/brand.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/page_bar.dart';
import '../data/staff_inbox.dart';
import '../domain/staff_message.dart';
import '../../../../core/design/widgets/sheet.dart';

/// The staff member's messages at this gym, newest first; unread ones in
/// bold. Opening one shows it in full and marks it read.
class InboxPage extends ConsumerStatefulWidget {
  const InboxPage({super.key});

  @override
  ConsumerState<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends ConsumerState<InboxPage> {
  @override
  void initState() {
    super.initState();
    unawaited(Future.microtask(ref.read(staffInboxProvider.notifier).refresh));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(staffInboxProvider);
    final inbox = ref.read(staffInboxProvider.notifier);
    return Scaffold(
      appBar: PageBar(title: l10n.deskInboxTitle),
      body: RefreshIndicator(
        onRefresh: inbox.refresh,
        child: NotificationListener<ScrollEndNotification>(
          onNotification: (notification) {
            if (notification.metrics.extentAfter < 200) unawaited(inbox.loadMore());
            return false;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              if (state.messages.isEmpty && !state.isLoading && state.failure == null) EmptyNote(l10n.deskInboxEmpty),
              for (final message in state.messages)
                LineRow(
                  onTap: () => showStaffMessage(context, message),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconCircle(
                        icon: _icon(message),
                        size: 40,
                        background: message.isRead ? AppColors.press : context.brand.primary,
                        color: message.isRead ? AppColors.ink : context.brand.onPrimary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: Text(message.title, style: textTheme.titleSmall)),
                                const SizedBox(width: 12),
                                Text(messageTime(message.createdAt), style: textTheme.bodySmall),
                              ],
                            ),
                            Text(
                              message.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (state.unreadCount > 0) ...[
                const SizedBox(height: 16),
                PrimaryButton(
                  key: const Key('mark-all-read'),
                  label: l10n.deskMarkAllRead,
                  tone: ButtonTone.quiet,
                  onPressed: inbox.markAllRead,
                ),
              ],
              if (state.failure case final failure?) LoadFailedCard(failure: failure, onRetry: inbox.refresh),
              if (state.isLoading) const LoadingNote(),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the message is about, at a glance.
IconData _icon(StaffMessage message) => switch (message.type) {
  StaffMessage.membersToCall => VoltIcons.people,
  StaffMessage.turnedAway => VoltIcons.door,
  StaffMessage.classesNeedATrainer => VoltIcons.people,
  StaffMessage.newLead => VoltIcons.lead,
  StaffMessage.cashHandedOver => VoltIcons.handOver,
  StaffMessage.someoneLate => VoltIcons.clock,
  StaffMessage.payToApprove || StaffMessage.paid => VoltIcons.wallet,
  StaffMessage.payAccountToConfirm => VoltIcons.bank,
  final type when StaffMessage.aboutTraining.contains(type) => VoltIcons.dumbbell,
  final type when StaffMessage.shiftsChanged.contains(type) => VoltIcons.calendar,
  final type when StaffMessage.aboutTimeOff.contains(type) => VoltIcons.sun,
  final type when StaffMessage.aboutSwaps.contains(type) => VoltIcons.swap,
  final type when StaffMessage.aboutMyPay.contains(type) => VoltIcons.wallet,
  _ => VoltIcons.mail,
};

/// The time today, or the date for older messages.
String messageTime(DateTime at) {
  final local = at.toLocal();
  final now = DateTime.now();
  final today = local.year == now.year && local.month == now.month && local.day == now.day;
  return today ? DateFormat.Hm().format(local) : DateFormat.MMMd().format(local);
}

/// Shows [message] in full and marks it read. Members to call live in the
/// staff panel, so that one links there.
Future<void> showStaffMessage(BuildContext context, StaffMessage message) {
  final container = ProviderScope.containerOf(context, listen: false);
  unawaited(container.read(staffInboxProvider.notifier).markRead(message.id));
  return showAppSheet<void>(context, builder: (context) => _MessageSheet(message: message));
}

class _MessageSheet extends ConsumerWidget {
  const _MessageSheet({required this.message});

  final StaffMessage message;

  /// The gym's staff panel: the site the API is on, at `/staff/{gym}`.
  Uri? _panel(WidgetRef ref) {
    final gym = switch (ref.read(deskSessionProvider)) {
      DeskSignedIn(gym: final gym?) => gym.slug,
      _ => null,
    };
    if (gym == null) return null;
    final api = Uri.parse(ref.read(envProvider).apiBaseUrl);
    return api.replace(path: '/staff/${Uri.encodeComponent(gym)}', query: null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final panel = message.type == StaffMessage.membersToCall ? _panel(ref) : null;
    // What it is about, when the desk has a page for it.
    final trainingId = StaffMessage.aboutTraining.contains(message.type) ? message.idOf('training_pack_id') : null;
    final leadId = message.type == StaffMessage.newLead ? message.idOf('lead_id') : null;
    final handoverId = message.type == StaffMessage.cashHandedOver ? message.idOf('cash_handover_id') : null;
    final timeOffId = StaffMessage.aboutTimeOff.contains(message.type) ? message.idOf('leave_request_id') : null;
    final payslipId = message.type == StaffMessage.paid ? message.idOf('month_pay_id') : null;
    final opens = switch ((message.type, message.idOf('member_id'), message.idOf('group_class_id'))) {
      _ when trainingId != null => (l10n.deskOpenTraining, VoltIcons.dumbbell, StaffRoutes.memberTraining(trainingId)),
      _ when handoverId != null => (l10n.cashOpenHandover, VoltIcons.cash, StaffRoutes.cashHandover(handoverId)),
      _ when leadId != null => (l10n.leadOpen, VoltIcons.lead, StaffRoutes.lead(leadId)),
      _ when StaffMessage.shiftsChanged.contains(message.type) => (
        l10n.shiftsOpen,
        VoltIcons.calendar,
        switch (message.dayOf('shifts_from')) {
          final day? => StaffRoutes.myShiftsFrom(day),
          null => StaffRoutes.myShifts,
        },
      ),
      _ when timeOffId != null => (l10n.timeOffOpen, VoltIcons.sun, StaffRoutes.timeOffRequest(timeOffId)),
      _ when StaffMessage.aboutSwaps.contains(message.type) => (
        l10n.swapOpen,
        VoltIcons.swap,
        StaffRoutes.swaps(message.idOf('shift_swap_id')),
      ),
      _ when message.type == StaffMessage.payToApprove => (
        l10n.staffPayOpen,
        VoltIcons.cash,
        switch (message.monthOf('pay_to_approve')) {
          final month? => StaffRoutes.staffPayIn(month),
          null => StaffRoutes.staffPay,
        },
      ),
      _ when message.type == StaffMessage.payAccountToConfirm => (
        l10n.payAccountsOpen,
        VoltIcons.bank,
        StaffRoutes.payAccounts,
      ),
      _ when payslipId != null => (l10n.payslipOpen, VoltIcons.receipt, StaffRoutes.payslip(payslipId)),
      _ when message.type == StaffMessage.paid || StaffMessage.aboutMyPay.contains(message.type) => (
        l10n.myPayOpen,
        VoltIcons.wallet,
        StaffRoutes.myPay,
      ),
      // That shift is on the rota, which the desk doesn't have; who is in
      // says whether they came meanwhile.
      (StaffMessage.someoneLate, _, _) => (l10n.staffInOpen, VoltIcons.people, StaffRoutes.staffInNow),
      (StaffMessage.turnedAway, final memberId?, _) => (
        l10n.memberOpenPage,
        VoltIcons.person,
        StaffRoutes.member(memberId),
      ),
      (StaffMessage.classesNeedATrainer, _, final classId?) => (
        l10n.deskOpenClass,
        VoltIcons.people,
        StaffRoutes.groupClass(classId),
      ),
      _ => null,
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTitle(title: message.title, body: DateFormat.yMMMd().add_Hm().format(message.createdAt.toLocal())),
            const SizedBox(height: 12),
            Text(message.body, style: textTheme.bodyLarge),
            if (opens case (final label, final icon, final route)) ...[
              const SizedBox(height: 20),
              PrimaryButton(
                key: const Key('message-open'),
                label: label,
                icon: icon,
                onPressed: () {
                  Navigator.of(context).pop();
                  unawaited(GoRouter.of(context).push(route));
                },
              ),
            ],
            if (panel != null) ...[
              const SizedBox(height: 20),
              PrimaryButton(
                label: l10n.deskOpenPanel,
                icon: VoltIcons.openOutside,
                tone: ButtonTone.quiet,
                onPressed: () => unawaited(launchUrl(panel, mode: LaunchMode.externalApplication)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
