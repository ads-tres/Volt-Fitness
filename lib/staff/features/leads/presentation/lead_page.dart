import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/member_search.dart';
import '../../desk/data/new_member_repository.dart';
import '../../desk/presentation/new_member_sheet.dart';
import '../../desk/presentation/welcome_member_sheet.dart';
import '../../plans/data/desk_plans_repository.dart';
import '../data/desk_leads_repository.dart';
import '../domain/desk_lead.dart';
import 'follow_up_sheet.dart';
import 'lead_form_sheet.dart';
import 'lead_text.dart';
import 'leads_page.dart';
import 'log_lead_sheet.dart';
import 'start_trial_sheet.dart';

/// One lead: where they stand and what the desk does next, from the first
/// call to a free trial and a plan, with everything logged so far.
class LeadPage extends ConsumerWidget {
  const LeadPage({super.key, required this.leadId});

  final int leadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = deskLeadProvider(leadId);
    final loaded = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(loaded.value?.name ?? l10n.leadsTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (loaded) {
            AsyncData(:final value) => _content(context, ref, value),
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(provider),
              ),
            ],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }

  void _say(BuildContext context, String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Loads the lead again and says [message], once something [changed].
  void _done(BuildContext context, WidgetRef ref, bool changed, String message) {
    if (!changed || !context.mounted) return;
    reloadLeads(ref.invalidate);
    _say(context, message);
  }

  /// Opens the member's page, where a plan can be sold, and shows on return
  /// whether they joined.
  Future<void> _openMember(BuildContext context, WidgetRef ref, int memberId) async {
    await context.push(StaffRoutes.member(memberId));
    if (context.mounted) reloadLeads(ref.invalidate);
  }

  /// Sells the lead a plan: on the page of the member with their phone, or,
  /// when there is none, once they are registered.
  Future<void> _sellPlan(BuildContext context, WidgetRef ref, DeskLead lead) async {
    final l10n = context.l10n;
    try {
      final typedPhone = lead.phone.startsWith('+251') ? '0${lead.phone.substring(4)}' : lead.phone;
      final found = await findMembers(ref.read(apiClientProvider), ref.read(deskSessionProvider), typedPhone);
      if (!context.mounted) return;
      final member = found.where((member) => member.phone == lead.phone).firstOrNull;
      if (member != null) return await _openMember(context, ref, member.id);
      final outcome = await showNewMemberSheet(
        context,
        filledIn: NewMember(fullName: lead.name, phone: typedPhone, email: lead.email ?? ''),
        leadSentBy: lead.referredBy?.name,
      );
      if (!context.mounted) return;
      if (outcome?.added case final added?) {
        await welcomeNewMember(context, added, onChanged: () {});
        if (context.mounted) reloadLeads(ref.invalidate);
      }
    } on Failure catch (failure) {
      if (context.mounted) _say(context, failureMessage(l10n, failure));
    }
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref, DeskLead lead) async {
    final l10n = context.l10n;
    try {
      await ref.read(deskLeadsRepositoryProvider).reopen(lead.id);
      if (context.mounted) _done(context, ref, true, l10n.leadReopened);
    } on Failure catch (failure) {
      if (context.mounted) _say(context, refusalMessage(l10n, failure));
    }
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, DeskLead lead) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final open = lead.status.isOpen;
    final trials = open && lead.trialStartedAt == null
        ? ref.watch(trialPlansProvider).value ?? const <DeskPlan>[]
        : const <DeskPlan>[];
    final branch = switch (ref.watch(deskSessionProvider)) {
      DeskSignedIn(branch: final branch?) => branch.name,
      _ => '',
    };

    Widget row(String label, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );

    Widget outlined(String key, IconData icon, String label, VoidCallback onPressed) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        key: Key(key),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );

    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(lead.name, style: textTheme.titleLarge),
        subtitle: Text(EthiopianPhone.format(lead.phone)),
        trailing: LeadCallButton(lead: lead),
      ),
      Text(leadStatusName(l10n, lead.status), key: const Key('lead-status'), style: textTheme.titleSmall),
      const Divider(height: 28, color: AppColors.line),
      if (open) ...[
        row(l10n.leadFollowUpOn, switch (lead.nextFollowUpOn) {
          final day? => dates.weekdayDate(day),
          null => l10n.leadNoDay,
        }, color: lead.isDue(ref.watch(todayProvider)) ? AppColors.danger : null),
        row(l10n.leadAssignedTo, lead.assignedTo?.name ?? l10n.leadNobody),
      ],
      if (lead.lostReason case final reason?) row(l10n.leadWhyLost, reason),
      if (lead.interest case final interest?) row(l10n.leadInterest, interest),
      row(l10n.leadSource, leadSourceName(l10n, lead.source)),
      if (lead.referredBy case final member?) row(l10n.leadSentBy, member.name),
      row(l10n.invoiceBranch, lead.branch?.name ?? l10n.leadBranchUnsure),
      if (lead.email case final email?) row(l10n.newMemberEmail, email),
      row(l10n.leadAddedOn, switch (lead.addedBy) {
        final name? => l10n.leadDayBy(leadDay(dates, lead.addedAt), name),
        null => leadDay(dates, lead.addedAt),
      }),
      if (lead.trialStartedAt case final at?) row(l10n.leadKindTrial, leadDay(dates, at)),
      if (lead.joinedAt case final at?) row(l10n.leadStatusJoined, leadDay(dates, at)),
      const SizedBox(height: 16),
      if (open)
        FilledButton.icon(
          key: const Key('log-lead'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () async {
            final logged = await showLogLeadSheet(context, lead);
            if (context.mounted) _done(context, ref, logged, l10n.leadLogged);
          },
          icon: const Icon(Icons.edit_note_rounded, size: 20),
          label: Text(l10n.leadLog, textAlign: TextAlign.center),
        ),
      if (trials.isNotEmpty)
        outlined('start-trial', Icons.card_giftcard_rounded, l10n.leadStartTrial, () async {
          final started = await showStartTrialSheet(context, lead, trials);
          if (context.mounted) _done(context, ref, started, l10n.leadOnTrialNow(lead.name, branch));
        }),
      if (lead.memberId case final memberId?)
        outlined('lead-member', Icons.person_rounded, l10n.memberOpenPage, () => _openMember(context, ref, memberId))
      else if (open)
        outlined(
          'sell-lead-plan',
          Icons.card_membership_rounded,
          l10n.leadSellPlan,
          () => _sellPlan(context, ref, lead),
        ),
      if (open) ...[
        outlined('follow-up-lead', Icons.event_rounded, l10n.leadFollowUp, () async {
          final saved = await showFollowUpSheet(context, lead);
          if (context.mounted) _done(context, ref, saved, l10n.leadFollowUpSaved);
        }),
        outlined('change-lead', Icons.edit_rounded, l10n.leadChange, () async {
          final changed = await showChangeLeadSheet(context, lead);
          if (context.mounted) _done(context, ref, changed, l10n.leadChanged);
        }),
      ],
      if (lead.status == LeadStatus.lost)
        outlined('reopen-lead', Icons.undo_rounded, l10n.leadReopen, () => _reopen(context, ref, lead)),
      Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 4),
        child: Text(l10n.leadHistory, style: textTheme.titleMedium),
      ),
      if (lead.history?.isEmpty ?? true)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(l10n.leadHistoryNone, style: textTheme.bodyMedium),
        ),
      for (final note in lead.history ?? const <LeadNote>[])
        Padding(
          key: Key('lead-note-${note.id}'),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  leadNoteName(l10n, note.kind),
                  '${leadDay(dates, note.at)}, ${dates.time(note.at)}',
                  ?note.by,
                ].join(' · '),
                style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
              Text(note.body, style: textTheme.bodyMedium),
            ],
          ),
        ),
      if (open) ...[
        const SizedBox(height: 12),
        TextButton.icon(
          key: const Key('lose-lead'),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () async {
            final lost = await askToCancel(
              context,
              name: 'lose-lead',
              title: l10n.leadLostTitle(lead.name),
              body: l10n.leadLostBody,
              confirmLabel: l10n.leadMarkLost,
              reasonLabel: l10n.leadLostReason,
              keepLabel: l10n.leadKeep,
              cancel: (reason) => ref.read(deskLeadsRepositoryProvider).lose(lead.id, reason: reason),
            );
            if (context.mounted) _done(context, ref, lost, l10n.leadMarkedLost);
          },
          icon: const Icon(Icons.cancel_outlined, size: 18),
          label: Text(l10n.leadMarkLost),
        ),
      ],
    ];
  }
}
