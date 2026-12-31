import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/l10n.dart';
import '../../gym/data/branches_repository.dart';
import '../domain/shifts.dart';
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
      IconButton(
        key: Key('$name-before'),
        tooltip: beforeTooltip,
        onPressed: onBefore,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Expanded(
        child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
      ),
      IconButton(
        key: Key('$name-after'),
        tooltip: afterTooltip,
        onPressed: onAfter,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );
}

/// One of the branches they work at, or all of them, which is null. Nothing
/// where there is just one.
class BranchChoice extends ConsumerWidget {
  const BranchChoice({super.key, required this.selected, required this.onSelected});

  final int? selected;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(deskBranchesProvider).value ?? const [];
    if (branches.length < 2) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final (id, name) in [
          (null, context.l10n.numbersAllBranches),
          for (final branch in branches) (branch.id, branch.name),
        ])
          ChoiceChip(
            key: Key('branch-${id ?? 'all'}'),
            label: Text(name),
            selected: selected == id,
            onSelected: (_) => onSelected(id),
          ),
      ],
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
    final textTheme = Theme.of(context).textTheme;
    String times(int count, int minutes) => [l10n.hoursTimes(count), durationText(l10n, minutes)].join(' · ');
    return Column(
      children: [
        for (final (label, figure) in [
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
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(figure, textAlign: TextAlign.end, style: textTheme.titleSmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
