import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../gym/data/branches_repository.dart';
import '../domain/shifts.dart';
import '../domain/requests.dart';
import 'shift_text.dart';

/// A month or week with the ones before and after it, on buttons with the
/// keys `{name}-before` and `{name}-after`.
class PeriodSwitcher extends StatelessWidget {
  const PeriodSwitcher({
    super.key,
    required this.name,
    required this.text,
    required this.beforeTooltip,
    required this.afterTooltip,
    required this.onBefore,
    required this.onAfter,
  });

  final String name;
  final String text;
  final String beforeTooltip;
  final String afterTooltip;
  final VoidCallback? onBefore;

  /// Null at the last there is.
  final VoidCallback? onAfter;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RoundButton(key: Key('$name-before'), icon: VoltIcons.back, tooltip: beforeTooltip, onPressed: onBefore),
      Expanded(
        child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
      ),
      RoundButton(key: Key('$name-after'), icon: VoltIcons.forward, tooltip: afterTooltip, onPressed: onAfter),
    ],
  );
}

/// One of the branches they work at, or all of them, which is null. Nothing
/// where there is just one.
class BranchChoice extends ConsumerWidget {
  const BranchChoice({super.key, required this.selected, required this.onSelected, this.name = 'branch'});

  final int? selected;
  final ValueChanged<int?> onSelected;

  /// Keys each `{name}-{id}`, and all of them `{name}-all`.
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(deskBranchesProvider).value ?? const [];
    if (branches.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SegmentBar<Object>(
        name: name,
        options: [('all', context.l10n.cashAll), for (final branch in branches) (branch.id, branch.name)],
        selected: selected ?? 'all',
        onSelected: (id) => onSelected(id is int ? id : null),
      ),
    );
  }
}

/// What someone worked in a month, a line for each figure there is.
class HoursFigures extends StatelessWidget {
  const HoursFigures({super.key, required this.hours});

  final MonthHours hours;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String times(int count, int minutes) => [l10n.hoursTimes(count), durationText(l10n, minutes)].join(' · ');
    return Column(
      children: [
        for (final (index, (label, figure)) in [
          (l10n.hoursWorked, durationText(l10n, hours.workedMinutes)),
          (
            l10n.hoursPlanned,
            [
              l10n.hoursShifts(hours.shifts),
              if (hours.shifts > 0) durationText(l10n, hours.plannedMinutes),
            ].join(' · '),
          ),
          if (hours.extraMinutes > 0) (l10n.hoursExtra, durationText(l10n, hours.extraMinutes)),
          if (hours.timesLate > 0) (l10n.hoursLate, times(hours.timesLate, hours.lateMinutes)),
          if (hours.timesLeftEarly > 0) (l10n.hoursLeftEarly, times(hours.timesLeftEarly, hours.earlyMinutes)),
          if (hours.missed > 0) (l10n.hoursMissed, l10n.hoursShifts(hours.missed)),
        ].indexed)
          DetailRow(label: label, value: figure, line: index > 0),
      ],
    );
  }
}

/// The annual days someone has left in their leave year, on a dial.
class AnnualLeaveLeft extends ConsumerWidget {
  const AnnualLeaveLeft(this.balance, {super.key});

  final LeaveBalance balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      key: const Key('my-leave-left'),
      children: [
        Dial(
          size: 72,
          total: balance.allowed,
          left: balance.left,
          child: ExcludeSemantics(child: DialNumber('${balance.left}', size: 22)),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(l10n.leaveLeftTitle, style: textTheme.titleSmall),
              Text(
                l10n.leaveLeftUntil(balance.left, balance.allowed, ref.watch(dateTextProvider).date(balance.endsOn)),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
