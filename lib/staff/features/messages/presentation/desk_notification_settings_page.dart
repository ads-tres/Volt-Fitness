import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/desk_settings.dart';
import '../../../core/page_bar.dart';
import '../data/staff_messages_repository.dart';
import '../domain/staff_message.dart';

String staffTopicName(AppLocalizations l10n, StaffTopic topic) => switch (topic) {
  StaffTopic.onlinePayments => l10n.deskTopicOnlinePayments,
  StaffTopic.refunds => l10n.deskTopicRefunds,
  StaffTopic.appFreezes => l10n.deskTopicAppFreezes,
  StaffTopic.membersToCall => l10n.deskTopicMembersToCall,
  StaffTopic.turnedAway => l10n.deskTopicTurnedAway,
  StaffTopic.training => l10n.trainingTitle,
  StaffTopic.classes => l10n.deskTopicClasses,
  StaffTopic.offers => l10n.deskTopicOffers,
  StaffTopic.cash => l10n.deskTopicCash,
  StaffTopic.leads => l10n.deskTopicLeads,
  StaffTopic.shifts => l10n.deskTopicShifts,
  StaffTopic.pay => l10n.staffPayTopic,
};

/// What the topic is about, when a gym may do without it.
DeskFeature? _featureOf(StaffTopic topic) => switch (topic) {
  StaffTopic.onlinePayments => DeskFeature.onlinePayments,
  StaffTopic.training => DeskFeature.training,
  StaffTopic.classes => DeskFeature.classes,
  StaffTopic.offers => DeskFeature.offers,
  StaffTopic.leads => DeskFeature.leads,
  StaffTopic.shifts => DeskFeature.shifts,
  StaffTopic.pay => DeskFeature.staffPay,
  _ => null,
};

/// How the staff member hears about each topic at this gym: by push, SMS,
/// both or neither. A switch takes effect at once; if the API refuses, it
/// goes back and says why.
class DeskNotificationSettingsPage extends ConsumerStatefulWidget {
  const DeskNotificationSettingsPage({super.key});

  @override
  ConsumerState<DeskNotificationSettingsPage> createState() => _DeskNotificationSettingsPageState();
}

class _DeskNotificationSettingsPageState extends ConsumerState<DeskNotificationSettingsPage> {
  Map<StaffTopic, StaffChannels>? _choices;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _failure = null);
    try {
      final choices = await ref.read(staffMessagesRepositoryProvider).preferences();
      if (mounted) setState(() => _choices = choices);
    } on Failure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    }
  }

  Future<void> _change(StaffTopic topic, {bool? push, bool? sms}) async {
    final before = _choices!;
    final current = before[topic]!;
    setState(() => _choices = {...before, topic: (push: push ?? current.push, sms: sms ?? current.sms)});
    try {
      final saved = await ref.read(staffMessagesRepositoryProvider).updatePreferences(topic, push: push, sms: sms);
      if (mounted) setState(() => _choices = saved);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() => _choices = before);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(switch (failure) {
              ValidationFailure(message: final message?) => message,
              _ => failureMessage(context.l10n, failure),
            }),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final choices = _choices;
    final package = ref.watch(deskPackageProvider);
    return Scaffold(
      appBar: PageBar(title: l10n.deskNotificationSettings),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (_failure case final failure? when choices == null)
            LoadFailedCard(failure: failure, onRetry: _load)
          else if (choices == null)
            const LoadingNote()
          else ...[
            for (final topic in StaffTopic.values)
              if (_featureOf(topic) case final feature when feature == null || package.shows(feature)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: SectionHeader(staffTopicName(l10n, topic), space: 0),
                ),
                TileLine(
                  child: SwitchListTile(
                    key: Key('${topic.apiName}.push'),
                    title: Text(l10n.deskChannelPush),
                    value: choices[topic]!.push,
                    onChanged: (on) => unawaited(_change(topic, push: on)),
                  ),
                ),
                TileLine(
                  child: SwitchListTile(
                    key: Key('${topic.apiName}.sms'),
                    title: Text(l10n.deskChannelSms),
                    value: choices[topic]!.sms,
                    onChanged: (on) => unawaited(_change(topic, sms: on)),
                  ),
                ),
              ],
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(l10n.deskQuietHours, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            ),
          ],
        ],
      ),
    );
  }
}
