import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/brand.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_settings.dart';
import '../../../core/page_bar.dart';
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
      appBar: PageBar(
        title: l10n.leadsTitle,
        actions: [
          if (ref.watch(deskPackageProvider).starts(DeskFeature.leads))
            RoundButton(
              key: const Key('add-lead'),
              icon: VoltIcons.plus,
              iconSize: 22,
              tooltip: l10n.leadAdd,
              background: context.brand.primary,
              color: context.brand.onPrimary,
              onPressed: () => unawaited(addLead(context)),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            SegmentBar<LeadFilter?>(
              name: 'leads',
              options: [
                for (final filter in LeadFilter.values)
                  (
                    filter,
                    switch (filter) {
                      LeadFilter.due => l10n.leadsDue,
                      LeadFilter.open => l10n.leadsOpen,
                      LeadFilter.trial => l10n.leadStatusTrial,
                      LeadFilter.joined => l10n.leadStatusJoined,
                      LeadFilter.lost => l10n.leadStatusLost,
                    },
                  ),
              ],
              // A search looks at all of them.
              selected: searching ? null : _filter,
              onSelected: (filter) => _show(filter!),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('search-leads'),
              controller: _search,
              onChanged: _onTyped,
              decoration: InputDecoration(
                hintText: l10n.deskSearchMembers,
                prefixIcon: const Icon(VoltIcons.search, size: 22),
              ),
            ),
            if (!searching && _filter == LeadFilter.due && leads.items.isNotEmpty) ...[
              const SizedBox(height: 22),
              SectionHeader(l10n.leadsToFollowUp, space: 2),
            ] else
              const SizedBox(height: 6),
            if (leads.items.isEmpty && !leads.isLoading && leads.failure == null)
              EmptyNote(!searching && _filter == LeadFilter.due ? l10n.leadsNoneDue : l10n.leadsNone),
            for (final lead in leads.items) _LeadTile(key: Key('lead-${lead.id}'), lead: lead),
            ...pagedFooter(context, leads, notifier.loadMore, notifier.refresh),
          ],
        ),
      ),
    );
  }
}

/// A lead in the list: where they stand, what they want, and when to follow
/// them up, in amber once that day has come, with a button to call them.
class _LeadTile extends ConsumerWidget {
  const _LeadTile({super.key, required this.lead});

  final DeskLead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final isDue = lead.isDue(ref.watch(todayProvider));
    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 13),
      onTap: () => unawaited(context.push(StaffRoutes.lead(lead.id))),
      child: Row(
        children: [
          Initials(
            name: lead.name,
            // Fainter until there is something to do for them.
            background: isDue ? AppColors.ink : AppColors.press,
            color: isDue ? Colors.white : AppColors.ink,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lead.name, style: textTheme.titleSmall),
                Text(
                  [
                    leadStatusName(l10n, lead.status),
                    leadSourceName(l10n, lead.source),
                    ?lead.branch?.name,
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
                if (lead.interest case final interest?)
                  Text(interest, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
                if (lead.nextFollowUpOn case final day?)
                  Text(
                    l10n.leadFollowUpDay(ref.watch(dateTextProvider).weekdayDate(day)),
                    style: textTheme.labelMedium?.copyWith(
                      color: isDue ? AppColors.attention : AppColors.textSecondary,
                    ),
                  ),
                if (lead.assignedTo case final staff?)
                  Text(l10n.leadAssignedToName(staff.name), style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          LeadCallButton(lead: lead),
        ],
      ),
    );
  }
}

/// Dials the lead.
class LeadCallButton extends StatelessWidget {
  const LeadCallButton({super.key, required this.lead});

  final DeskLead lead;

  @override
  Widget build(BuildContext context) => RoundButton(
    icon: VoltIcons.call,
    tooltip: context.l10n.numbersCall(EthiopianPhone.format(lead.phone)),
    onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: lead.phone))),
  );
}
