import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../../attendance/presentation/visit_card.dart';
import '../../payments/data/billing_repository.dart';
import '../data/inbox_controller.dart';
import '../domain/app_notification.dart';
import 'notification_routes.dart';
import 'push_permission_card.dart';
import '../../../core/design/widgets/sheet.dart';

/// Everything the gym and Volt told the member, newest first, grouped by
/// day. A tap opens what it is about; gym news opens in full.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(inboxProvider);
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(todayProvider);
    final controller = ref.read(inboxProvider.notifier);

    // One row per day header or notification.
    final rows = <Object>[];
    LocalDate? previousDay;
    for (final notification in state.items) {
      final day = LocalDate.of(notification.createdAt.toLocal());
      if (day != previousDay) rows.add(day);
      rows.add(notification);
      previousDay = day;
    }

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
              child: ScreenHeader(
                onBack: () => context.pop(),
                title: l10n.notificationsTitle,
                trailing: state.unreadCount > 0
                    ? RoundButton(
                        icon: VoltIcons.allRead,
                        tooltip: l10n.markAllRead,
                        onPressed: () => _markAllRead(context, ref),
                      )
                    : null,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  itemCount: rows.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const PushPermissionCard(padding: EdgeInsets.only(bottom: 8));
                    }
                    if (index == rows.length + 1) return _Footer(state: state, onRetry: controller.loadMore);
                    if (index >= rows.length - 4 && !state.reachedEnd && !state.isLoading && state.failure == null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadMore());
                    }
                    return switch (rows[index - 1]) {
                      final LocalDate day => Padding(
                        padding: EdgeInsets.only(top: index == 1 ? 8 : 24),
                        child: Semantics(
                          header: true,
                          child: Text(visitDayLabel(l10n, dates, day, today), style: textTheme.titleLarge),
                        ),
                      ),
                      final AppNotification notification => NotificationTile(
                        notification: notification,
                        onTap: () => openNotification(context, ref, notification),
                      ),
                      _ => const SizedBox.shrink(),
                    };
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(inboxProvider.notifier).markAllRead();
    } on Failure catch (failure) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(context.l10n, failure))));
    }
  }
}

/// Marks it read and opens what it is about, or shows it in full when it
/// points at nothing.
void openNotification(BuildContext context, WidgetRef ref, AppNotification notification) {
  unawaited(ref.read(inboxProvider.notifier).markRead(notification.id));
  // Payments may have loaded them before this one was given.
  if (isAboutTheirCodes(notification.type)) ref.invalidate(memberPromoCodesProvider);
  switch (notificationRoute(notification.type, notification.data)) {
    case final route?:
      context.go(route);
    case null:
      unawaited(showNotificationSheet(context, notification));
  }
}

Future<void> showNotificationSheet(BuildContext context, AppNotification notification) =>
    showAppSheet<void>(context, builder: (context) => _NotificationSheet(notification: notification));

class NotificationTile extends ConsumerWidget {
  const NotificationTile({super.key, required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final unread = !notification.isRead;
    return LineRow(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconCircle(icon: topicIcon(notification.topic)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: textTheme.titleSmall?.copyWith(fontWeight: unread ? FontWeight.w700 : FontWeight.w500),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(ref.watch(dateTextProvider).time(notification.createdAt), style: textTheme.bodySmall),
                    if (unread)
                      Semantics(
                        label: context.l10n.unread,
                        child: Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsetsDirectional.only(start: 8, top: 6),
                          decoration: BoxDecoration(color: context.brand.primary, shape: BoxShape.circle),
                        ),
                      ),
                  ],
                ),
                if (notification.body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(notification.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationSheet extends ConsumerWidget {
  const _NotificationSheet({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final day = visitDayLabel(l10n, dates, LocalDate.of(notification.createdAt.toLocal()), ref.watch(todayProvider));
    return SheetFrame(
      title: notification.title,
      body: '$day · ${dates.time(notification.createdAt)}',
      children: [
        Text(notification.body, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 24),
        PrimaryButton(label: l10n.done, tone: ButtonTone.quiet, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final InboxState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.failure case final failure? when state.items.isEmpty || !state.reachedEnd) {
      return LoadFailedCard(failure: failure, onRetry: onRetry);
    }
    if (state.isLoading) {
      return const LoadingNote();
    }
    if (state.items.isEmpty) return EmptyNote('${context.l10n.noNotifications}\n${context.l10n.noNotificationsBody}');
    return const SizedBox.shrink();
  }
}
