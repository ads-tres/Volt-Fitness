import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/push/push_service.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../l10n/app_localizations.dart';
import '../data/inbox_controller.dart';
import '../domain/app_notification.dart';
import 'notification_routes.dart';
import 'push_permission_card.dart';

/// Which topics the member gets pushes for at the selected gym, and
/// whether the phone lets the app notify at all.
class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(notificationPreferencesProvider);
    final push = ref.watch(pushServiceProvider);

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            ScreenHeader(onBack: () => context.pop(), title: l10n.notificationsTitle),
            const SizedBox(height: 18),
            if (!push.isAvailable)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: NoticeBlock(icon: VoltIcons.info, title: l10n.pushUnavailable, quiet: true),
              ),
            const PushPermissionCard(padding: EdgeInsets.only(bottom: 20)),
            SectionHeader(l10n.notifyMeAbout, space: 0),
            switch (preferences) {
              AsyncData(:final value) => Column(
                children: [for (final topic in _shownTopics(ref)) _TopicSwitch(topic: topic, enabled: value[topic])],
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(notificationPreferencesProvider),
              ),
              _ => const LoadingNote(),
            },
            const SizedBox(height: 14),
            Text(l10n.inboxKeepsAll, style: textTheme.bodySmall),
            if (ref.watch(envProvider).usesFakeBackend) ...[const SizedBox(height: 28), const _FakePushButton()],
          ],
        ),
      ),
    );
  }
}

/// The topics the gym can send something about.
List<NotificationTopic> _shownTopics(WidgetRef ref) {
  bool shows(GymFeature feature) => ref.watch(gymShowsProvider(feature));
  return [
    for (final topic in NotificationTopic.values)
      if (switch (topic) {
        // Progress is told about with training.
        NotificationTopic.training => shows(GymFeature.training) || shows(GymFeature.progress),
        NotificationTopic.classes => shows(GymFeature.classes),
        _ => true,
      })
        topic,
  ];
}

class _TopicSwitch extends ConsumerWidget {
  const _TopicSwitch({required this.topic, required this.enabled});

  final NotificationTopic topic;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final (title, hint) = _describe(l10n);
    // The whole row flips the switch, like the phone's own settings.
    return MergeSemantics(
      child: LineRow(
        padding: const EdgeInsets.symmetric(vertical: 10),
        onTap: () => _set(context, ref, !enabled),
        child: Row(
          children: [
            Icon(topicIcon(topic), size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  Text(hint, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(value: enabled, onChanged: (value) => _set(context, ref, value)),
          ],
        ),
      ),
    );
  }

  (String, String) _describe(AppLocalizations l10n) => switch (topic) {
    NotificationTopic.membership => (l10n.topicMembership, l10n.topicMembershipHint),
    NotificationTopic.training => (l10n.topicTraining, l10n.topicTrainingHint),
    NotificationTopic.classes => (l10n.topicClasses, l10n.topicClassesHint),
    NotificationTopic.payments => (l10n.topicPayments, l10n.topicPaymentsHint),
    NotificationTopic.visits => (l10n.topicVisits, l10n.topicVisitsHint),
    NotificationTopic.announcements => (l10n.topicAnnouncements, l10n.topicAnnouncementsHint),
  };

  Future<void> _set(BuildContext context, WidgetRef ref, bool value) async {
    try {
      await ref.read(notificationPreferencesProvider.notifier).set(topic, value);
    } on Failure catch (failure) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(context.l10n, failure))));
    }
  }
}

/// Dev builds only, in English: asks the fake backend for a notification
/// and delivers it a moment later, as FCM would.
class _FakePushButton extends ConsumerWidget {
  const _FakePushButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
    onPressed: () async {
      // Read up front: the member may leave the page while it waits.
      final api = ref.read(apiClientProvider);
      final push = ref.read(pushServiceProvider);
      try {
        final response = dataObject(await api.post('/dev/fake-push'));
        final message = PushMessage(
          title: response.optional<String>('title'),
          body: response.optional<String>('body'),
          data: {
            for (final MapEntry(:key, :value) in response.field<Map<String, dynamic>>('data').entries) key: '$value',
          },
        );
        await Future<void>.delayed(const Duration(seconds: 2));
        if (push case final FakePushService fake) fake.deliver(message);
      } on Failure catch (failure) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(context.l10n, failure))));
      }
    },
    icon: const Icon(VoltIcons.bell),
    label: const Text('Send a test notification'),
  );
}
