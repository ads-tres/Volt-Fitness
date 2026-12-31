import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app/staff_routes.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/drawer_repository.dart';
import '../domain/drawer.dart';

String handoverStatusName(AppLocalizations l10n, CashHandover handover) => switch (handover.status) {
  HandoverStatus.waiting => handover.isLate ? l10n.cashLate : l10n.cashWaiting,
  HandoverStatus.confirmed => l10n.cashConfirmedStatus,
  HandoverStatus.banked => l10n.cashBankedStatus,
  HandoverStatus.cancelled => l10n.memberStatusCancelled,
  HandoverStatus.unknown => l10n.statusUnknown,
};

/// "Oct 14, 2026, 6:42 AM", in the phone's timezone.
String handoverMoment(DateText dates, DateTime at) => '${dates.date(LocalDate.of(at.toLocal()))}, ${dates.time(at)}';

/// Cash handed over or banked, the latest first: every one for owners and
/// accountants, their branches' for managers, and those they gave or were
/// given for receptionists.
class HandoversPage extends ConsumerStatefulWidget {
  const HandoversPage({super.key});

  @override
  ConsumerState<HandoversPage> createState() => _HandoversPageState();
}

class _HandoversPageState extends ConsumerState<HandoversPage> {
  /// Null for all.
  HandoverStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final provider = cashHandoversProvider(_status);
    final handovers = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    return Scaffold(
      appBar: PageBar(title: l10n.cashHandovers),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (status, label) in [
                  (null, l10n.cashAll),
                  (HandoverStatus.waiting, l10n.cashWaiting),
                  (HandoverStatus.confirmed, l10n.cashConfirmedStatus),
                  (HandoverStatus.banked, l10n.cashBankedStatus),
                ])
                  ChoiceChip(
                    key: Key('handovers-${status?.name ?? 'all'}'),
                    label: Text(label),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (handovers.items.isEmpty && !handovers.isLoading && handovers.failure == null)
              EmptyNote(l10n.cashHandoversNone),
            for (final handover in handovers.items)
              TileLine(
                child: ListTile(
                  key: Key('handover-${handover.id}'),
                  contentPadding: EdgeInsets.zero,
                  onTap: () => unawaited(context.push(StaffRoutes.cashHandover(handover.id))),
                  leading: Icon(handover.to == null ? VoltIcons.bank : VoltIcons.swap, color: AppColors.textSecondary),
                  title: Text('${handover.from.name} → ${handover.to?.name ?? l10n.cashToTheBank}'),
                  subtitle: Text(
                    [
                      '${handover.branchName} · ${handoverMoment(dates, handover.handedAt)}',
                      handoverStatusName(l10n, handover),
                    ].join('\n'),
                  ),
                  trailing: Text(
                    handover.amount.format(languageCode),
                    style: textTheme.titleSmall?.copyWith(
                      color: handover.isLate && handover.status == HandoverStatus.waiting ? AppColors.attention : null,
                      decoration: handover.status == HandoverStatus.cancelled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ),
            ...pagedFooter(context, handovers, notifier.loadMore, notifier.refresh),
          ],
        ),
      ),
    );
  }
}
