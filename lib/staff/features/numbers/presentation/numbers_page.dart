import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/brand.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_settings.dart';
import '../../../core/page_bar.dart';
import '../../desk/data/new_member_repository.dart';
import '../../scan/presentation/check_in_result.dart';
import '../data/numbers_repository.dart';
import '../domain/desk_numbers.dart';
import 'members_to_call.dart';

/// The gym's figures at the desk: check-ins, money and what is owed (for
/// those who see money), members, leads, busy hours and the members to call, for
/// today or the last 7 or 30 days, at this branch or every branch.
class NumbersPage extends ConsumerStatefulWidget {
  const NumbersPage({super.key});

  @override
  ConsumerState<NumbersPage> createState() => _NumbersPageState();
}

class _NumbersPageState extends ConsumerState<NumbersPage> {
  NumbersPeriod _period = NumbersPeriod.today;
  bool _allBranches = false;

  NumbersQuery get _query => (period: _period, allBranches: _allBranches);

  String _periodName(AppLocalizations l10n, NumbersPeriod period) => switch (period) {
    NumbersPeriod.today => l10n.numbersToday,
    NumbersPeriod.week => l10n.numbersWeek,
    NumbersPeriod.month => l10n.numbersMonth,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final numbers = ref.watch(numbersProvider(_query));
    return Scaffold(
      appBar: PageBar(
        title: l10n.numbersTitle,
        actions: [
          if (ref.watch(deskRolesProvider).maySeeRevenueInsights &&
              ref.watch(deskPackageProvider).shows(DeskFeature.insights))
            RoundButton(
              key: const Key('month-by-month'),
              icon: VoltIcons.bars,
              tooltip: l10n.numbersMonthByMonth,
              onPressed: () => context.push(StaffRoutes.insights),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(numbersProvider(_query).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            SegmentBar<NumbersPeriod>(
              options: [for (final period in NumbersPeriod.values) (period, _periodName(l10n, period))],
              selected: _period,
              onSelected: (period) => setState(() => _period = period),
            ),
            TileLine(
              child: SwitchListTile(
                title: Text(l10n.numbersAllBranches),
                value: _allBranches,
                onChanged: (on) => setState(() => _allBranches = on),
              ),
            ),
            const SizedBox(height: 14),
            switch (numbers) {
              AsyncData(:final value) => _Figures(
                numbers: value,
                insideMinutes: _allBranches ? null : ref.watch(insideMinutesProvider).value,
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(numbersProvider(_query)),
              ),
              _ => const LoadingNote(),
            },
          ],
        ),
      ),
    );
  }
}

class _Figures extends ConsumerWidget {
  const _Figures({required this.numbers, this.insideMinutes});

  final DeskNumbers numbers;

  /// After how many minutes the branch counts a member as gone.
  final int? insideMinutes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final package = ref.watch(deskPackageProvider);
    String format(Money money) => money.format(languageCode);
    final money = numbers.money;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (money != null) ...[
          Text(l10n.numbersTaken, style: textTheme.bodySmall),
          BigAmount(
            key: const Key('taken'),
            number: money.net.number(languageCode),
            unit: money.net.unit(languageCode),
          ),
          if (money.takenAtTheShop case final shop?)
            Text('${l10n.numbersShop}: ${format(shop)}', style: textTheme.bodySmall),
          const SizedBox(height: 18),
        ],
        _FigureGrid(
          figures: [
            if (numbers.insideNow case final inside?)
              _Figure(
                key: const Key('inside-now'),
                title: l10n.numbersInsideNow,
                value: '${inside.total}',
                note: insideMinutes == null ? l10n.numbersInsideNowLately : l10n.numbersInsideNowHint(insideMinutes!),
              ),
            _Figure(
              key: const Key('check-ins'),
              title: l10n.numbersCheckIns,
              value: '${numbers.letIn}',
              note: l10n.numbersTurnedAway(numbers.turnedAway),
            ),
            if (numbers.owed case final owed?)
              _Figure(
                key: const Key('owed'),
                title: l10n.numbersOwed,
                value: owed.total.number(languageCode),
                note: l10n.numbersOwedMembers(owed.members),
              ),
            _Figure(
              key: const Key('active'),
              title: l10n.numbersActive,
              value: '${numbers.activeMembers}',
              note: l10n.numbersNewCount(numbers.newMembers),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _BusyHours(byHour: numbers.checkInsByHour),
        const SizedBox(height: AppSpace.section),
        MembersToCall(members: numbers.toCall),
        if (money != null)
          _Details(
            title: l10n.numbersMoney,
            rows: [
              (l10n.numbersReceived, format(money.received)),
              (l10n.numbersRefunded, format(money.refunded)),
              for (final MapEntry(:key, :value) in money.byMethod.entries)
                (paymentMethodName(l10n, key), format(value)),
              (l10n.numbersOpenLinks(money.openLinks), format(money.openLinksAmount)),
              (l10n.numbersRefundsNeeded(money.refundsNeeded), format(money.refundsNeededAmount)),
              if (money.overdueInvoices case final overdue? when overdue.count > 0)
                (l10n.numbersOverdueInvoices(overdue.count), format(overdue.amount)),
              if (money.lateParts case final late? when late.count > 0)
                (l10n.numbersLateParts(late.count), format(late.amount)),
              if (money.productsRunningLow > 0) (l10n.numbersLowStock, '${money.productsRunningLow}'),
            ],
            links: [
              if (numbers.owed != null && package.shows(DeskFeature.invoices))
                ('see-invoices', VoltIcons.receipt, l10n.numbersSeeInvoices, StaffRoutes.invoices),
              if (money.takenAtTheShop != null && package.shows(DeskFeature.shop))
                ('see-shop', VoltIcons.bag, l10n.numbersSeeShop, StaffRoutes.shop),
            ],
          ),
        _Details(
          title: l10n.numbersCheckIns,
          rows: [
            for (final (code, count) in numbers.turnedAwayByReason.take(3)) (deskReason(l10n, code), '$count'),
            if (numbers.insideNow case final inside? when inside.branches.length > 1)
              for (final (name, count) in inside.branches) ('${l10n.numbersInsideNow}, $name', '$count'),
          ],
        ),
        _Details(
          title: l10n.numbersMembers,
          rows: [
            (l10n.numbersSoldAtDesk, '${numbers.soldAtTheDesk}'),
            (l10n.numbersSoldInApp, '${numbers.soldInTheApp}'),
          ],
        ),
        if (numbers.leads case final leads? when package.shows(DeskFeature.leads))
          _Details(
            key: const Key('numbers-leads'),
            title: l10n.leadsTitle,
            rows: [
              (l10n.numbersNew, '${leads.added}'),
              (l10n.numbersTrials, '${leads.trials}'),
              (l10n.numbersJoined, '${leads.joined}'),
              if (leads.shareJoined case final share?) (l10n.numbersShareJoined, '$share%'),
            ],
            links: [('see-leads', VoltIcons.lead, l10n.numbersSeeLeads, StaffRoutes.leads)],
          ),
      ],
    );
  }
}

/// Two figures to a row, each under a line.
class _FigureGrid extends StatelessWidget {
  const _FigureGrid({required this.figures});

  final List<Widget> figures;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 10,
    children: [
      for (var row = 0; row < figures.length; row += 2)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Expanded(child: figures[row]),
            Expanded(child: row + 1 < figures.length ? figures[row + 1] : const SizedBox.shrink()),
          ],
        ),
    ],
  );
}

class _Figure extends StatelessWidget {
  const _Figure({super.key, required this.title, required this.value, required this.note});

  final String title;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.only(top: 14, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(title, style: textTheme.bodySmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: textTheme.headlineMedium),
          ),
          Text(note, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// The figures behind the big ones, and where to see them. Nothing when
/// there are none.
class _Details extends StatelessWidget {
  const _Details({super.key, required this.title, required this.rows, this.links = const []});

  final String title;
  final List<(String, String)> rows;

  /// The key, icon, name and route of each.
  final List<(String, IconData, String, String)> links;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty && links.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title),
          for (final (index, (label, value)) in rows.indexed) DetailRow(label: label, value: value, line: index > 0),
          for (final (index, (key, icon, label, route)) in links.indexed)
            SettingRow(
              key: Key(key),
              icon: icon,
              label: label,
              lineAbove: index == 0,
              onTap: () => context.push(route),
            ),
        ],
      ),
    );
  }
}

/// Who came in at each hour of the gym's day, as bars: the busiest, or the
/// one tapped, in the gym's colour, with its number.
class _BusyHours extends StatefulWidget {
  const _BusyHours({required this.byHour});

  final List<int> byHour;

  @override
  State<_BusyHours> createState() => _BusyHoursState();
}

class _BusyHoursState extends State<_BusyHours> {
  int? _chosen;

  static String _name(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final byHour = widget.byHour;
    final most = byHour.fold(0, max);
    // From six to nine in the evening, and further when someone came then.
    final came = [
      for (final (hour, count) in byHour.indexed)
        if (count > 0) hour,
    ];
    final first = came.isEmpty ? 6 : min(6, came.first);
    final last = came.isEmpty ? 21 : max(21, came.last);
    final shown = _chosen ?? (most == 0 ? null : byHour.indexOf(most));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          padding: const EdgeInsets.only(top: 20),
          child: SectionHeader(
            l10n.numbersBusyHours,
            space: 16,
            action: shown == null || shown >= byHour.length
                ? null
                : Text('${_name(shown)} · ${byHour[shown]}', style: textTheme.labelLarge),
          ),
        ),
        SizedBox(
          height: 92,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var hour = first; hour <= last && hour < byHour.length; hour++)
                Expanded(
                  child: Semantics(
                    label: '${_name(hour)} · ${byHour[hour]}',
                    button: true,
                    selected: hour == shown,
                    child: GestureDetector(
                      key: Key('hour-$hour'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _chosen = hour),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          height: most == 0 ? 2 : 2 + 90 * byHour[hour] / most,
                          decoration: BoxDecoration(
                            color: hour == shown ? context.brand.primary : AppColors.bar,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.only(top: 6),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var part = 0; part <= 3; part++)
                  Text(
                    _name(first + ((last - first) * part / 3).round()),
                    style: textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
