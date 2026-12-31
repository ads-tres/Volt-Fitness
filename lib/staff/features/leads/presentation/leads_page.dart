import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_settings.dart';
import '../../../core/paged_list.dart';
import '../data/desk_leads_repository.dart';
import '../domain/desk_lead.dart';
import 'lead_form_sheet.dart';
import 'lead_text.dart';

/// People who asked about joining. It opens on those to follow up today;
/// a search looks through all of them.
class LeadsPage extends ConsumerStatefulWidget {
  const LeadsPage({super.key});

  @override
  ConsumerState<LeadsPage> createState() => _LeadsPageState();
}

class _LeadsPageState extends ConsumerState<LeadsPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  var _typed = '';
  var _filter = LeadFilter.due;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onTyped(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _typed = text.trim());
    });
  }

  void _show(LeadFilter filter) {
    _debounce?.cancel();
    _search.clear();
    setState(() {
      _typed = '';
      _filter = filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final searching = _typed.length >= 2;
    final provider = deskLeadsProvider((filter: _filter, search: searching ? _typed : ''));
    final leads = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.leadsTitle),
        actions: [
          if (ref.watch(deskPackageProvider).starts(DeskFeature.leads))
            IconButton(
              key: const Key('add-lead'),
              tooltip: l10n.leadAdd,
              onPressed: () => unawaited(addLead(context)),
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextField(
              key: const Key('search-leads'),
              controller: _search,
              onChanged: _onTyped,
              decoration: InputDecoration(
                labelText: l10n.deskSearchMembers,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final filter in LeadFilter.values)
                  ChoiceChip(
                    key: Key('leads-${filter.name}'),
                    label: Text(switch (filter) {
                      LeadFilter.due => l10n.leadsDue,
                      LeadFilter.open => l10n.leadsOpen,
                      LeadFilter.trial => l10n.leadStatusTrial,
                      LeadFilter.joined => l10n.leadStatusJoined,
                      LeadFilter.lost => l10n.leadStatusLost,
                    }),
                    selected: !searching && _filter == filter,
                    onSelected: (_) => _show(filter),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (leads.items.isEmpty && !leads.isLoading && leads.failure == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  !searching && _filter == LeadFilter.due ? l10n.leadsNoneDue : l10n.leadsNone,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            for (final lead in leads.items) _LeadTile(key: Key('lead-${lead.id}'), lead: lead),
            ...pagedFooter(context, leads, notifier.loadMore, notifier.refresh),
          ],
        ),
      ),
    );
  }
}

/// A lead in the list: where they stand, what they want, and when to follow
/// them up, in red once that day has come.
class _LeadTile extends ConsumerWidget {
  const _LeadTile({super.key, required this.lead});

  final DeskLead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => unawaited(context.push(StaffRoutes.lead(lead.id))),
      title: Text(lead.name, style: textTheme.titleMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text([leadStatusName(l10n, lead.status), leadSourceName(l10n, lead.source), ?lead.branch?.name].join(' · ')),
          if (lead.interest case final interest?) Text(interest, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (lead.nextFollowUpOn case final day?)
            Text(
              l10n.leadFollowUpDay(ref.watch(dateTextProvider).weekdayDate(day)),
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: lead.isDue(ref.watch(todayProvider)) ? AppColors.danger : null,
              ),
            ),
          if (lead.assignedTo case final staff?) Text(l10n.leadAssignedToName(staff.name)),
        ],
      ),
      trailing: LeadCallButton(lead: lead),
    );
  }
}

/// Dials the lead.
class LeadCallButton extends StatelessWidget {
  const LeadCallButton({super.key, required this.lead});

  final DeskLead lead;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.numbersCall(EthiopianPhone.format(lead.phone)),
    onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: lead.phone))),
    icon: const Icon(Icons.phone_rounded),
  );
}
